import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Manages local compressed photo attachments inside `<baseDir>/media/YYYY/MM/`.
class MediaStorageService {
  MediaStorageService({
    required Directory baseDirectory,
    ImagePicker? picker,
    Uuid? uuid,
  })  : _baseDir = baseDirectory,
        _picker = picker ?? ImagePicker(),
        _uuid = uuid ?? const Uuid();

  final Directory _baseDir;
  final ImagePicker _picker;
  final Uuid _uuid;
  final Map<String, bool> _existsCache = <String, bool>{};

  String get basePath => _baseDir.path;

  /// Cached existence check for stored media paths so widgets avoid repeated
  /// synchronous `stat()` syscalls during scroll and hover rebuilds.
  bool fileExistsCached(String relativePath) {
    final cached = _existsCache[relativePath];
    if (cached != null) return cached;
    try {
      final exists = resolveFile(relativePath).existsSync();
      _existsCache[relativePath] = exists;
      return exists;
    } catch (_) {
      _existsCache[relativePath] = false;
      return false;
    }
  }

  /// Picks an image from [source], optionally crops it on mobile, compresses
  /// to max 1920px @ JPEG 85, and stores it under `media/YYYY/MM/<uuid>.jpg`.
  Future<StagedPhoto?> pickAndCropPhoto({
    required ImageSource source,
    Color? toolbarColor,
    Color? toolbarWidgetColor,
    DateTime? now,
  }) {
    return _pickAndCropInternal(
      source: source,
      toolbarTitle: 'Crop Photo',
      maxWidth: 1920,
      maxHeight: 1920,
      initialPreset: CropAspectRatioPreset.original,
      presets: const [
        CropAspectRatioPreset.original,
        CropAspectRatioPreset.square,
        CropAspectRatioPreset.ratio4x3,
        CropAspectRatioPreset.ratio16x9,
      ],
      subdir: '',
      toolbarColor: toolbarColor,
      toolbarWidgetColor: toolbarWidgetColor,
      now: now,
    );
  }

  /// Picks an image from [source], crops with a wide 16:9 default preset for
  /// daily cover banners, and stores it under `media/banners/YYYY/MM/<uuid>.jpg`.
  Future<StagedPhoto?> pickAndCropBanner({
    required ImageSource source,
    Color? toolbarColor,
    Color? toolbarWidgetColor,
    DateTime? now,
  }) {
    return _pickAndCropInternal(
      source: source,
      toolbarTitle: 'Crop Daily Cover',
      maxWidth: 2048,
      maxHeight: 1200,
      initialPreset: CropAspectRatioPreset.ratio16x9,
      presets: const [
        CropAspectRatioPreset.ratio16x9,
        CropAspectRatioPreset.ratio5x3,
        CropAspectRatioPreset.ratio4x3,
        CropAspectRatioPreset.original,
      ],
      subdir: 'banners',
      toolbarColor: toolbarColor,
      toolbarWidgetColor: toolbarWidgetColor,
      now: now,
    );
  }

  Future<StagedPhoto?> _pickAndCropInternal({
    required ImageSource source,
    required String toolbarTitle,
    required int maxWidth,
    required int maxHeight,
    required CropAspectRatioPreset initialPreset,
    required List<CropAspectRatioPreset> presets,
    required String subdir,
    Color? toolbarColor,
    Color? toolbarWidgetColor,
    DateTime? now,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: maxWidth.toDouble(),
      maxHeight: maxHeight.toDouble(),
      imageQuality: 85,
    );
    if (picked == null) return null;

    var sourceFilePath = picked.path;

    if (Platform.isAndroid || Platform.isIOS) {
      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 85,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: toolbarTitle,
            toolbarColor: toolbarColor ?? const Color(0xFF0E8A8A),
            toolbarWidgetColor: toolbarWidgetColor ?? Colors.white,
            initAspectRatio: initialPreset,
            lockAspectRatio: false,
            aspectRatioPresets: presets,
          ),
          IOSUiSettings(
            title: toolbarTitle,
            aspectRatioPresets: presets,
          ),
        ],
      );
      if (cropped == null) {
        return null;
      }
      sourceFilePath = cropped.path;
    }

    return persistExternalFile(
      File(sourceFilePath),
      now: now,
      subdir: subdir,
    );
  }

  /// Copies an existing local image file into `media/[subdir]/YYYY/MM/<uuid>.jpg`.
  Future<StagedPhoto> persistExternalFile(
    File sourceFile, {
    DateTime? now,
    String subdir = '',
  }) async {
    final stamp = now ?? DateTime.now();
    final year = stamp.year.toString().padLeft(4, '0');
    final month = stamp.month.toString().padLeft(2, '0');
    final ext = _normalizedExtension(sourceFile.path);
    final fileName = '${_uuid.v4()}$ext';
    final relativePath = subdir.isEmpty
        ? p.posix.join('media', year, month, fileName)
        : p.posix.join('media', subdir, year, month, fileName);

    final targetFile = resolveFile(relativePath);
    await targetFile.parent.create(recursive: true);
    await sourceFile.copy(targetFile.path);
    final sizeBytes = await targetFile.length();
    _existsCache[relativePath] = true;

    return StagedPhoto(
      relativePath: relativePath,
      sizeBytes: sizeBytes,
    );
  }

  /// Resolves a stored POSIX [relativePath] safely inside [_baseDir].
  File resolveFile(String relativePath) {
    final normalizedRel = p.normalize(
      relativePath.replaceAll('/', p.separator),
    );
    final fullPath = p.normalize(p.join(_baseDir.path, normalizedRel));
    final rootPath = p.normalize(_baseDir.path);
    if (!p.isWithin(rootPath, fullPath)) {
      throw ArgumentError('Unsafe media path outside app directory: $relativePath');
    }
    return File(fullPath);
  }

  /// Deletes local media files for [relativePaths], ignoring missing files.
  Future<void> deleteRelativePaths(Iterable<String> relativePaths) async {
    for (final rel in relativePaths) {
      _existsCache.remove(rel);
      try {
        final file = resolveFile(rel);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {
        // Ignore invalid or already-deleted paths during cleanup.
      }
    }
  }

  String _normalizedExtension(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    if (ext == '.jpg' || ext == '.jpeg' || ext == '.png' || ext == '.webp') {
      return ext;
    }
    return '.jpg';
  }
}
