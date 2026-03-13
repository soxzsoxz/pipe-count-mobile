import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:image_picker/image_picker.dart';
import 'package:flutter_vision/flutter_vision.dart';
import 'package:image/image.dart' as img_lib;
import 'package:permission_handler/permission_handler.dart';
import 'package:gal/gal.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.init();
  runApp(
    const MaterialApp(debugShowCheckedModeBanner: false, home: HomeScreen()),
  );
}

// 📦 คลาสเก็บการตั้งค่า
class AppSettings {
  static bool saveToGallery = false;
  static String? customPath;
  static String rootName = "iPhone";
  static int folderStructure = 0;
  static List<String> formTemplates = [];

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    formTemplates =
        prefs.getStringList('formTemplates') ??
        ["Project", "Location", "Inspector", "Date"];
    saveToGallery = prefs.getBool('saveToGallery') ?? false;
    customPath = prefs.getString('customPath');
    rootName = prefs.getString('rootName') ?? "iPhone";
    folderStructure = prefs.getInt('folderStructure') ?? 0;
  }

  static Future<void> saveFormTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('formTemplates', formTemplates);
  }

  static Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('saveToGallery', saveToGallery);
    await prefs.setString('rootName', rootName);
    await prefs.setInt('folderStructure', folderStructure);
    if (customPath != null) {
      await prefs.setString('customPath', customPath!);
    }
  }
}

enum EditMode { view, add, remove }

Future<String> _processAndSaveImage(Map<String, dynamic> params) async {
  try {
    final Uint8List rawPngBytes = params['rawPngBytes'];
    final Uint8List originalBytes = params['originalBytes'];
    final String path = params['path'];
    final String fileName = params['fileName'];
    final bool isInput = params['isInput'];

    if (isInput) {
      final File file = File("$path/$fileName");
      await file.writeAsBytes(originalBytes, flush: true);
      return file.path;
    }

    img_lib.Image? baseImage = img_lib.decodeImage(rawPngBytes);
    if (baseImage == null) throw "Cannot decode image";

    final jpgBytes = img_lib.encodeJpg(baseImage, quality: 100);
    final File file = File("$path/$fileName");
    await file.writeAsBytes(jpgBytes, flush: true);

    return file.path;
  } catch (e) {
    throw Exception("Save Error: $e");
  }
}

// ==================== 1. หน้าแรก (Home) ====================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _showSettingsMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
      ),
      backgroundColor: Colors.white,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              _buildMenuTile(
                "Save Configuration",
                "ตั้งค่าโฟลเดอร์และการบันทึก",
                Icons.save_as_rounded,
                Colors.orangeAccent,
                () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SaveSettingsScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 15),
              _buildMenuTile(
                "Form Template",
                "แก้ไขหัวข้อฟอร์ม",
                Icons.assignment_rounded,
                Colors.purpleAccent,
                () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FormSettingsScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 30),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMenuTile(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: const Text(
          "Pipe Counter AI",
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: IconButton(
              icon: const Icon(
                Icons.settings_rounded,
                color: Colors.black87,
                size: 28,
              ),
              onPressed: _showSettingsMenu,
            ),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blueAccent.withOpacity(0.2),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 80,
                  color: Colors.blueAccent,
                ),
              ),
              const SizedBox(height: 40),
              const Text(
                "พร้อมนับท่อหรือยัง?",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 40),
              _buildModernButton(
                context,
                Icons.camera_alt_rounded,
                "ถ่ายภาพใหม่",
                const Color(0xFF4A90E2),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const DetectionScreen(source: ImageSource.camera),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildModernButton(
                context,
                Icons.photo_library_rounded,
                "เลือกจากอัลบั้ม",
                const Color(0xFF50E3C2),
                textColor: Colors.teal[900]!,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const DetectionScreen(source: ImageSource.gallery),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernButton(
    BuildContext context,
    IconData icon,
    String label,
    Color color, {
    Color textColor = Colors.white,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(icon, size: 32, color: textColor),
                const SizedBox(width: 20),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 18,
                  color: textColor.withOpacity(0.7),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SaveSettingsScreen extends StatefulWidget {
  const SaveSettingsScreen({super.key});
  @override
  State<SaveSettingsScreen> createState() => _SaveSettingsScreenState();
}

class _SaveSettingsScreenState extends State<SaveSettingsScreen> {
  late TextEditingController _rootController;
  @override
  void initState() {
    super.initState();
    _rootController = TextEditingController(text: AppSettings.rootName);
  }

  void _updateSettings() {
    setState(() {
      AppSettings.rootName = _rootController.text.isEmpty
          ? "iPhone"
          : _rootController.text;
    });
    AppSettings.saveSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Save Configuration",
          style: TextStyle(color: Colors.black),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "ตำแหน่งการบันทึก",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),
            _buildOptionTile(
              "Gallery (อัลบั้มรูป)",
              Icons.photo_album_rounded,
              AppSettings.saveToGallery,
              () {
                setState(() => AppSettings.saveToGallery = true);
                AppSettings.saveSettings();
              },
            ),
            const SizedBox(height: 10),
            _buildOptionTile(
              "Download/Pictures (แนะนำ)",
              Icons.folder_open_rounded,
              !AppSettings.saveToGallery,
              () {
                setState(() => AppSettings.saveToGallery = false);
                AppSettings.saveSettings();
              },
            ),
            if (!AppSettings.saveToGallery) ...[
              const SizedBox(height: 30),
              const Divider(),
              const SizedBox(height: 20),
              const Text(
                "โครงสร้างโฟลเดอร์ (Folder Structure)",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _rootController,
                decoration: const InputDecoration(
                  labelText: "ชื่อ Root Folder",
                  hintText: "เช่น iPhone, Site-A",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.folder_shared),
                ),
                onChanged: (_) => _updateSettings(),
              ),
              const SizedBox(height: 20),
              _buildRadioTile("รายวัน (.../2569/2/6)", 0),
              _buildRadioTile("รายเดือน (.../2569/2)", 1),
              _buildRadioTile("รายปี (.../2569)", 2),
              _buildRadioTile("รวมใน Root (.../iPhone)", 3),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRadioTile(String title, int value) {
    return RadioListTile<int>(
      title: Text(title),
      value: value,
      groupValue: AppSettings.folderStructure,
      activeColor: Colors.blueAccent,
      onChanged: (val) {
        setState(() => AppSettings.folderStructure = val!);
        AppSettings.saveSettings();
      },
    );
  }

  Widget _buildOptionTile(
    String title,
    IconData icon,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blueAccent.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.blueAccent : Colors.grey[300]!,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? Colors.blueAccent : Colors.grey),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: isSelected ? Colors.blueAccent : Colors.black87,
                ),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: Colors.blueAccent,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }
}

class FormSettingsScreen extends StatefulWidget {
  const FormSettingsScreen({super.key});
  @override
  State<FormSettingsScreen> createState() => _FormSettingsScreenState();
}

class _FormSettingsScreenState extends State<FormSettingsScreen> {
  void _showAddDialog() {
    TextEditingController c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("เพิ่มหัวข้อ"),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("ยกเลิก"),
          ),
          ElevatedButton(
            onPressed: () {
              if (c.text.isNotEmpty) {
                setState(() => AppSettings.formTemplates.add(c.text));
                AppSettings.saveFormTemplates();
                Navigator.pop(context);
              }
            },
            child: const Text("เพิ่ม"),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(int index, String oldName) {
    TextEditingController c = TextEditingController(text: oldName);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("แก้ไข"),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("ยกเลิก"),
          ),
          ElevatedButton(
            onPressed: () {
              if (c.text.isNotEmpty) {
                setState(() => AppSettings.formTemplates[index] = c.text);
                AppSettings.saveFormTemplates();
                Navigator.pop(context);
              }
            },
            child: const Text("บันทึก"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Form Template",
          style: TextStyle(color: Colors.black),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add),
        label: const Text("เพิ่มหัวข้อ"),
        backgroundColor: Colors.blueAccent,
      ),
      body: ReorderableListView(
        padding: const EdgeInsets.all(16),
        onReorder: (oldIndex, newIndex) {
          setState(() {
            if (oldIndex < newIndex) newIndex -= 1;
            final item = AppSettings.formTemplates.removeAt(oldIndex);
            AppSettings.formTemplates.insert(newIndex, item);
          });
          AppSettings.saveFormTemplates();
        },
        children: [
          for (int i = 0; i < AppSettings.formTemplates.length; i++)
            Card(
              key: ValueKey(AppSettings.formTemplates[i]),
              child: ListTile(
                leading: const Icon(Icons.drag_indicator),
                title: Text(AppSettings.formTemplates[i]),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () =>
                          _showEditDialog(i, AppSettings.formTemplates[i]),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        setState(() => AppSettings.formTemplates.removeAt(i));
                        AppSettings.saveFormTemplates();
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ==================== 2. หน้าตรวจจับเดี่ยว ====================
class DetectionScreen extends StatefulWidget {
  final ImageSource source;
  const DetectionScreen({super.key, required this.source});

  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen> {
  late FlutterVision vision;
  final ImagePicker _picker = ImagePicker();
  File? _imageFile;
  Uint8List? _imageBytes;
  ui.Image? _decodedImage;
  List<Map<String, dynamic>> _detections = [];
  List<List<Map<String, dynamic>>> _history = [];
  bool _isModelLoaded = false;
  bool _isAnalyzing = false;
  bool _hasAnalyzed = false;
  bool _isSaving = false;
  final TransformationController _transformationController =
      TransformationController();
  bool _isInitialScaleSet = false;
  Map<String, String> _formData = {};
  EditMode _editMode = EditMode.view;
  double _manualPipeSize = 40.0;
  Offset _magnifierPosition = Offset.zero;
  bool _showMagnifier = false;

  @override
  void initState() {
    super.initState();
    vision = FlutterVision();
    for (var key in AppSettings.formTemplates) {
      _formData[key] = "";
    }
    loadModel().then((_) => pickImage(widget.source));
  }

  Future<void> loadModel() async {
    await vision.loadYoloModel(
      labels: 'assets/labels.txt',
      modelPath: 'assets/new3_float16.tflite',
      modelVersion: "yolov8",
      quantization: false,
      numThreads: 4,
      useGpu: false,
    );
    setState(() => _isModelLoaded = true);
  }

  Future<void> pickImage(ImageSource source) async {
    final XFile? photo = await _picker.pickImage(
      source: source,
      imageQuality: 100,
    );
    if (photo == null) {
      if (mounted && _imageFile == null) Navigator.pop(context);
      return;
    }
    File image = File(photo.path);
    Uint8List bytes = await image.readAsBytes();
    ui.Image decoded = await decodeImageFromList(bytes);
    setState(() {
      _imageFile = image;
      _imageBytes = bytes;
      _decodedImage = decoded;
      _hasAnalyzed = false;
      _detections = [];
      _history = [];
      _isInitialScaleSet = false;
      _editMode = EditMode.view;
      _transformationController.value = Matrix4.identity();
      _formData.clear();
      for (var key in AppSettings.formTemplates) {
        _formData[key] = "";
      }
    });
  }

  Uint8List _enhanceImage(Uint8List imageBytes) {
    try {
      img_lib.Image? originalImage = img_lib.decodeImage(imageBytes);
      if (originalImage == null) return imageBytes;
      img_lib.adjustColor(
        originalImage,
        contrast: 1.5,
        saturation: 1.0,
        brightness: 1.0,
      );
      return Uint8List.fromList(img_lib.encodeJpg(originalImage, quality: 100));
    } catch (e) {
      return imageBytes;
    }
  }

  List<Map<String, dynamic>> _filterDetections(
    List<Map<String, dynamic>> detections,
    int imgW,
    int imgH,
  ) {
    List<Map<String, dynamic>> sizeFiltered = [];
    double maxPipeRatio = 0.20;
    for (var d in detections) {
      final box = d["box"];
      double w = box[2] - box[0];
      double h = box[3] - box[1];
      if (w > imgW * maxPipeRatio || h > imgH * maxPipeRatio) continue;
      if (w < 10 || h < 10) continue;
      sizeFiltered.add(d);
    }
    return _removeDuplicates(sizeFiltered);
  }

  List<Map<String, dynamic>> _removeDuplicates(
    List<Map<String, dynamic>> detections,
  ) {
    if (detections.isEmpty) return [];
    List<Map<String, dynamic>> boxes = detections.map((d) {
      final box = d["box"];
      double w = box[2] - box[0];
      double h = box[3] - box[1];
      double cx = box[0] + w / 2;
      double cy = box[1] + h / 2;
      double area = w * h;
      double radius = math.max(w, h) / 2;
      return {
        "original": d,
        "cx": cx,
        "cy": cy,
        "radius": radius,
        "area": area,
        "suppressed": false,
      };
    }).toList();
    boxes.sort((a, b) => b["area"].compareTo(a["area"]));
    for (int i = 0; i < boxes.length; i++) {
      if (boxes[i]["suppressed"]) continue;
      for (int j = i + 1; j < boxes.length; j++) {
        if (boxes[j]["suppressed"]) continue;
        double dx = boxes[i]["cx"] - boxes[j]["cx"];
        double dy = boxes[i]["cy"] - boxes[j]["cy"];
        double distance = math.sqrt(dx * dx + dy * dy);
        double bigRadius = boxes[i]["radius"];
        if (distance < bigRadius * 1.0) boxes[j]["suppressed"] = true;
      }
    }
    return boxes
        .where((b) => !b["suppressed"])
        .map((b) => b["original"] as Map<String, dynamic>)
        .toList();
  }

  void _saveToHistory() {
    List<Map<String, dynamic>> current = _detections
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    if (_history.length > 10) _history.removeAt(0);
    _history.add(current);
  }

  void _undo() {
    if (_history.isNotEmpty) {
      setState(() {
        _detections = _history.removeLast();
      });
    }
  }

  Future<void> startCounting() async {
    if (_imageBytes == null || _isAnalyzing) return;
    setState(() => _isAnalyzing = true);

    Uint8List enhancedBytes = _enhanceImage(_imageBytes!);
    final results = await vision.yoloOnImage(
      bytesList: enhancedBytes,
      imageHeight: _decodedImage!.height,
      imageWidth: _decodedImage!.width,
      iouThreshold: 0.45,
      confThreshold: 0.15,
      classThreshold: 0.15,
    );

    final cleanResults = _filterDetections(
      results,
      _decodedImage!.width,
      _decodedImage!.height,
    );

    cleanResults.sort((a, b) {
      double yA = a["box"][1];
      double yB = b["box"][1];
      if ((yA - yB).abs() < 50) return a["box"][0].compareTo(b["box"][0]);
      return yA.compareTo(yB);
    });

    double averageSize = 40.0;
    if (cleanResults.isNotEmpty) {
      double totalSize = 0;
      for (var d in cleanResults) {
        final box = d["box"];
        double w = box[2] - box[0];
        double h = box[3] - box[1];
        totalSize += math.max(w, h);
      }
      averageSize = totalSize / cleanResults.length;
      averageSize = averageSize.clamp(10.0, 200.0);
    }

    setState(() {
      _detections = cleanResults;
      _isAnalyzing = false;
      _hasAnalyzed = true;
      _history.clear();
      _manualPipeSize = averageSize;
    });
  }

  void _handleTapDown(TapDownDetails details) {
    if (_editMode == EditMode.view) return;
    setState(() {
      _showMagnifier = true;
      _magnifierPosition = details.localPosition;
    });
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() => _showMagnifier = false);
    if (_editMode == EditMode.view || _decodedImage == null) return;

    _saveToHistory();

    double tapX = details.localPosition.dx;
    double tapY = details.localPosition.dy;

    if (_editMode == EditMode.add) {
      setState(() {
        double radius = _manualPipeSize / 2;
        _detections.add({
          "box": [
            tapX - radius,
            tapY - radius,
            tapX + radius,
            tapY + radius,
            1.0,
          ],
          "class": "pipe",
        });
      });
    } else if (_editMode == EditMode.remove) {
      setState(() {
        _detections.removeWhere((d) {
          final box = d["box"];
          double cx = box[0] + (box[2] - box[0]) / 2;
          double cy = box[1] + (box[3] - box[1]) / 2;
          double dist = math.sqrt(
            math.pow(tapX - cx, 2) + math.pow(tapY - cy, 2),
          );
          return dist < (_manualPipeSize / 2 * 1.5);
        });
      });
    }
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    if (_editMode != EditMode.view) {
      setState(() => _magnifierPosition = details.localPosition);
    }
  }

  void _resetZoom() {
    setState(() {
      _isInitialScaleSet = false;
    });
  }

  // ================== ฟังก์ชัน Save รูปภาพที่อัปเดตสิทธิ์การเข้าถึงแล้ว ==================
  Future<void> _executeSaveProcess() async {
    setState(() => _isSaving = true);
    try {
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      double imgW = _decodedImage!.width.toDouble();
      double imgH = _decodedImage!.height.toDouble();

      double padding = imgW * 0.03;
      double baseFontSize = imgW * 0.022;
      double lineHeight = baseFontSize * 1.5;

      double headerH = lineHeight * 2.0;
      double countH = lineHeight * 1.2;
      double formH = AppSettings.formTemplates.length * lineHeight;
      double footerHeight = headerH + countH + formH + (padding * 2);
      double totalHeight = imgH + footerHeight;

      final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, imgW, totalHeight));
      canvas.drawRect(
        Rect.fromLTWH(0, 0, imgW, totalHeight),
        Paint()..color = Colors.white,
      );
      final painter = ResultPainter(
        image: _decodedImage!,
        detections: _detections,
      );
      painter.paint(canvas, Size(imgW, imgH));

      double currentY = imgH + padding;

      void drawText(
        String text,
        double x,
        double y,
        double width, {
        bool isRightAlign = false,
        bool isBold = false,
        Color color = Colors.black,
      }) {
        final textStyle = ui.TextStyle(
          color: color,
          fontSize: baseFontSize,
          fontWeight: isBold ? ui.FontWeight.bold : ui.FontWeight.normal,
        );
        final paragraphBuilder =
            ui.ParagraphBuilder(
                ui.ParagraphStyle(
                  textAlign: isRightAlign ? TextAlign.right : TextAlign.left,
                ),
              )
              ..pushStyle(textStyle)
              ..addText(text);
        final paragraph = paragraphBuilder.build();
        paragraph.layout(ui.ParagraphConstraints(width: width));
        canvas.drawParagraph(paragraph, Offset(x, y));
      }

      drawText(
        "PIPE INSPECTION REPORT",
        padding,
        currentY,
        imgW - padding * 2,
        isBold: true,
      );
      drawText(
        "Date: ${DateTime.now().toString().split('.')[0]}",
        padding,
        currentY,
        imgW - padding * 2,
        isRightAlign: true,
        color: Colors.grey,
      );
      currentY += lineHeight * 1.2;

      drawText(
        "Total Count: ${_detections.length}",
        padding,
        currentY,
        imgW - padding * 2,
        isBold: true,
        color: const Color(0xFF1064EB),
      );
      currentY += lineHeight * 1.2;

      for (var key in AppSettings.formTemplates) {
        String val = _formData[key] ?? "-";
        drawText("$key: $val", padding, currentY, imgW - padding * 2);
        currentY += lineHeight;
      }

      final picture = recorder.endRecording();
      final img = await picture.toImage(imgW.toInt(), totalHeight.toInt());
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      final rawPngBytes = byteData!.buffer.asUint8List();

      DateTime now = DateTime.now();

      // ขอสิทธิ์แบบหว่านแหให้คลุม Android เก่าและใหม่ เพื่อป้องกัน Error 13
      if (Platform.isAndroid) {
        await Permission.storage.request();
        await Permission.manageExternalStorage.request();
        await Permission.photos.request();
      }

      if (AppSettings.saveToGallery) {
        // โหมดที่ 1: บันทึกลงอัลบั้มรูป (Gallery) โดยใช้แพ็กเกจ gal
        String tempDir = Directory.systemTemp.path;
        String timeId = "${now.hour}${now.minute}${now.second}";
        String tempPath = "$tempDir/PipeResult_$timeId.jpg";

        File tempFile = File(tempPath);
        await tempFile.writeAsBytes(rawPngBytes, flush: true);

        await Gal.putImage(tempPath);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("บันทึกรูปลงอัลบั้ม (Gallery) สำเร็จ!"),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // โหมดที่ 2: บันทึกลงโฟลเดอร์ Download แบบกำหนดโครงสร้าง
        int thaiYear = now.year + 543;
        String month = now.month.toString();
        String day = now.day.toString();
        String basePath =
            "/storage/emulated/0/Download/Pipecount/${AppSettings.rootName}";

        if (AppSettings.folderStructure == 0) {
          basePath += "/$thaiYear/$month/$day";
        } else if (AppSettings.folderStructure == 1) {
          basePath += "/$thaiYear/$month";
        } else if (AppSettings.folderStructure == 2) {
          basePath += "/$thaiYear";
        }

        String inputPath = "$basePath/input_photo";
        String resultPath = "$basePath/result_photo";

        await Directory(inputPath).create(recursive: true);
        await Directory(resultPath).create(recursive: true);

        String timeId = "${now.hour}${now.minute}${now.second}";
        String datePrefix = "${now.year}-${now.month}-${now.day}";
        String inputFileName = "PipeInput_$datePrefix-$timeId.jpg";
        String resultFileName = "PipeResult_$datePrefix-$timeId.jpg";

        await compute(_processAndSaveImage, {
          'rawPngBytes': Uint8List(0),
          'originalBytes': _imageBytes,
          'path': inputPath,
          'fileName': inputFileName,
          'isInput': true,
        });

        await compute(_processAndSaveImage, {
          'rawPngBytes': rawPngBytes,
          'originalBytes': _imageBytes,
          'path': resultPath,
          'fileName': resultFileName,
          'isInput': false,
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Saved to: $resultPath"),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  void _onSavePressed() async {
    bool isFormEmpty = _formData.values.every((v) => v.isEmpty);
    if (isFormEmpty && AppSettings.formTemplates.isNotEmpty) {
      final String? action = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("เตือนความจำ"),
          content: const Text("ยังไม่ได้กรอกข้อมูลฟอร์ม ต้องการกรอกก่อนไหม?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, "CANCEL"),
              child: const Text("ยกเลิก", style: TextStyle(color: Colors.red)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, "SKIP"),
              child: const Text(
                "ไม่, ข้ามไปเลย",
                style: TextStyle(color: Colors.grey),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, "FILL"),
              child: const Text("กรอกข้อมูล"),
            ),
          ],
        ),
      );

      if (action == "CANCEL" || action == null) return;
      if (action == "FILL") {
        final bool? filled = await _showInputFormDialog();
        if (filled != true) return;
      }
    }
    _executeSaveProcess();
  }

  Future<bool?> _showInputFormDialog() async {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Data Form"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: AppSettings.formTemplates
                .map(
                  (l) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      decoration: InputDecoration(
                        labelText: l,
                        border: const OutlineInputBorder(),
                      ),
                      controller: TextEditingController(text: _formData[l]),
                      onChanged: (v) => _formData[l] = v,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("ยกเลิก", style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("ตกลง"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (_decodedImage != null && !_isInitialScaleSet) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (_decodedImage == null) return;
                    final double scaleX =
                        constraints.maxWidth / _decodedImage!.width;
                    final double scaleY =
                        constraints.maxHeight / _decodedImage!.height;
                    final double initialScale = math.min(scaleX, scaleY);
                    final double offsetX =
                        (constraints.maxWidth -
                            (_decodedImage!.width * initialScale)) /
                        2.0;
                    final double offsetY =
                        (constraints.maxHeight -
                            (_decodedImage!.height * initialScale)) /
                        2.0;
                    _transformationController.value = Matrix4.identity()
                      ..translate(offsetX, offsetY)
                      ..scale(initialScale);
                    _isInitialScaleSet = true;
                    setState(() {});
                  });
                }
                return _decodedImage == null
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : InteractiveViewer(
                        transformationController: _transformationController,
                        boundaryMargin: const EdgeInsets.all(500),
                        minScale: 0.05,
                        maxScale: 10.0,
                        constrained: false,
                        panEnabled: _editMode == EditMode.view,
                        scaleEnabled: _editMode == EditMode.view,
                        child: GestureDetector(
                          onTapDown: _editMode == EditMode.view
                              ? null
                              : _handleTapDown,
                          onTapUp: _editMode == EditMode.view
                              ? null
                              : _handleTapUp,
                          onPanUpdate: _editMode == EditMode.view
                              ? null
                              : _handlePanUpdate,
                          child: SizedBox(
                            width: _decodedImage!.width.toDouble(),
                            height: _decodedImage!.height.toDouble(),
                            child: CustomPaint(
                              painter: ResultPainter(
                                image: _decodedImage!,
                                detections: _hasAnalyzed ? _detections : [],
                                editMode: _editMode,
                                cursorSize: _manualPipeSize,
                              ),
                            ),
                          ),
                        ),
                      );
              },
            ),
          ),

          if (_showMagnifier && _editMode != EditMode.view)
            Positioned(
              left: _magnifierPosition.dx - 50,
              top: _magnifierPosition.dy - 120,
              child: RawMagnifier(
                decoration: const MagnifierDecoration(
                  shape: CircleBorder(
                    side: BorderSide(color: Colors.white, width: 2),
                  ),
                  shadows: [BoxShadow(blurRadius: 10, color: Colors.black54)],
                ),
                size: const Size(100, 100),
                magnificationScale: 2.0,
              ),
            ),

          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                color: Colors.black54,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios,
                        color: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Text(
                      _hasAnalyzed
                          ? "Total: ${_detections.length}"
                          : "Pipe Counter",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_hasAnalyzed)
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.assignment,
                              color: Colors.yellowAccent,
                            ),
                            onPressed: _showInputFormDialog,
                            tooltip: "กรอกข้อมูล",
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.refresh,
                              color: Colors.white,
                            ),
                            onPressed: _resetZoom,
                            tooltip: "รีเซ็ตมุมมอง",
                          ),
                        ],
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
          ),

          if (_isAnalyzing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 20),
                    Text(
                      "Processing...",
                      style: TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ],
                ),
              ),
            ),

          if (_hasAnalyzed)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                decoration: const BoxDecoration(
                  color: Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_editMode != EditMode.view) ...[
                      Row(
                        children: [
                          Text(
                            "Size: ${_manualPipeSize.toInt()}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Expanded(
                            child: Slider(
                              value: _manualPipeSize,
                              min: 10,
                              max: 200,
                              activeColor: _editMode == EditMode.add
                                  ? Colors.greenAccent
                                  : Colors.redAccent,
                              onChanged: (val) =>
                                  setState(() => _manualPipeSize = val),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.undo, color: Colors.white),
                            onPressed: _undo,
                            tooltip: "Undo",
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildToolButton(
                          Icons.pan_tool_rounded,
                          "Move",
                          _editMode == EditMode.view,
                          Colors.blueAccent,
                          () => setState(() => _editMode = EditMode.view),
                        ),
                        _buildToolButton(
                          Icons.add_circle_outline_rounded,
                          "Add",
                          _editMode == EditMode.add,
                          Colors.greenAccent,
                          () => setState(() => _editMode = EditMode.add),
                        ),
                        _buildToolButton(
                          Icons.remove_circle_outline_rounded,
                          "Remove",
                          _editMode == EditMode.remove,
                          Colors.redAccent,
                          () => setState(() => _editMode = EditMode.remove),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isSaving ? null : _onSavePressed,
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save_alt_rounded),
                            label: const Text("บันทึกรูปภาพ"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

          if (!_hasAnalyzed && !_isAnalyzing)
            Positioned(
              bottom: 40,
              left: 20,
              right: 20,
              child: ElevatedButton.icon(
                onPressed: startCounting,
                icon: const Icon(Icons.play_arrow_rounded, size: 30),
                label: const Text(
                  "เริ่มนับท่อ",
                  style: TextStyle(fontSize: 20),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(50),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildToolButton(
    IconData icon,
    String label,
    bool isSelected,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? color : Colors.grey[800]!),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? color : Colors.grey),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== 3. ตัวช่วยวาดผลลัพธ์ (ResultPainter คงเดิม) ====================
class ResultPainter extends CustomPainter {
  final ui.Image image;
  final List<dynamic> detections;
  final EditMode editMode;
  final double cursorSize;

  ResultPainter({
    required this.image,
    required this.detections,
    this.editMode = EditMode.view,
    this.cursorSize = 40.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImage(image, Offset.zero, Paint());
    final Paint fillPaint = Paint()
      ..color = Colors.white.withOpacity(0.7)
      ..style = PaintingStyle.fill;
    final List<Color> borderColors = [
      Colors.redAccent,
      Colors.green,
      Colors.blueAccent,
    ];

    int rowIndex = 0;
    double? rowStartY;

    for (int i = 0; i < detections.length; i++) {
      final detection = detections[i];
      final box = detection["box"];
      final double y1 = box[1];

      if (i == 0) {
        rowStartY = y1;
      } else {
        if ((y1 - rowStartY!).abs() > 50) {
          rowIndex++;
          rowStartY = y1;
        }
      }
      final Color currentColor = borderColors[rowIndex % borderColors.length];

      final Rect rect = Rect.fromLTRB(box[0], box[1], box[2], box[3]);
      final Offset center = rect.center;
      final double rawRadius =
          (rect.width < rect.height ? rect.width : rect.height) / 2;
      final double radius = rawRadius * 0.9;

      canvas.drawCircle(center, radius, fillPaint);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = currentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.0, radius * 0.08),
      );

      final int pipeNumber = i + 1;
      final double fontSize = math.max(8.0, radius * 0.9);
      final TextSpan textSpan = TextSpan(
        text: '$pipeNumber',
        style: TextStyle(
          color: Colors.black,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      );
      final TextPainter textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          center.dx - (textPainter.width / 2),
          center.dy - (textPainter.height / 2),
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant ResultPainter oldDelegate) => true;
}
