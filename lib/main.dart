import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:ffi/ffi.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:win32_registry/win32_registry.dart';
import 'package:web_socket_channel/io.dart';

import 'package:win32/win32.dart';

Directory folder = Directory.current;
List immaz = [];
var style = "";
late Map text;
bool download = false;
String number = "0";
String site = "https://www.walltaker.com";

Future<void> main() async {
  SharedPreferences prefs = await SharedPreferences.getInstance();

  //number
  number = prefs.getString("number") ?? "0";
  if (!prefs.containsKey("number")) {
    prefs.setString("number", number);
  }

  //site
  site = prefs.getString("site") ?? "https://www.walltaker.com";
  if (!prefs.containsKey("site")) {
    prefs.setString("site", site);
  }

  //download
  download = prefs.getBool("download") ?? false;
  if (!prefs.containsKey("download")) {
    prefs.setBool("download", download);
  }

  if (folder.listSync().isNotEmpty) {
    for (var pat in folder.listSync()) {
      if (pat.existsSync() &&
              pat.runtimeType.toString() != "_Directory" &&
              pat.path.split(".").last == "png" ||
          pat.path.split(".").last == "jpeg" ||
          pat.path.split(".").last == "jpg") {
        immaz.add(pat);
      }
    }
  }

  if (!Directory("${folder.path}\\WTCheckerTemp\\").existsSync()) {
    Directory("${folder.path}\\WTCheckerTemp\\").createSync(recursive: true);
  } else {
    Directory("${folder.path}\\WTCheckerTemp\\").deleteSync(recursive: true);
    Directory("${folder.path}\\WTCheckerTemp\\").createSync(recursive: true);
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WTChecker',
      theme: ThemeData(
        colorScheme: const ColorScheme.dark(
          surface: Color.fromARGB(255, 36, 36, 36),
          primary: Colors.red,
        ),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'WTChecker'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  String postUrl = '';
  bool online = false;
  String thumb = '';
  String tempImage = '';

  var header = {'User-Agent': 'Walltaker-Checker/'};
  bool setter = true;
  bool isNsfw = true;
  String status = '';
  String setBy = 'nobody';
  bool colorsIconsA = false;
  Map data = {};
  bool setNumber = false;
  TextEditingController numberController = TextEditingController();
  TextEditingController siteController = TextEditingController();

  IOWebSocketChannel? _channel;
  StreamSubscription? _subscription;

  Icon sfw = const Icon(Icons.child_friendly, color: Colors.red);

  void wallpape(String path) {
    final pathPtr = path.toNativeUtf16();

    SystemParametersInfo(
      SPI_SETDESKWALLPAPER,
      0,
      pathPtr,
      SPIF_UPDATEINIFILE | SPIF_SENDCHANGE,
    );
  }

  void sfwF() {
    if (isNsfw == false) {
      sfw = const Icon(Icons.child_friendly, color: Colors.red);
      setState(() {
        isNsfw = true;
      });
    } else {
      sfw = const Icon(Icons.image, color: Colors.green);
      setState(() {
        isNsfw = false;
      });
    }
  }

  void panicF() {
    checkerStopSocket();
    setState(() {
      status = "Panic";
      setter = false;
      postUrl = "";
    });

    if (immaz.isNotEmpty) {
      wallpape(immaz.first.path);
    } else {
      wallpape("${folder.path}\\data\\flutter_assets\\image\\default.jpg");
    }
    Timer(const Duration(seconds: 2), () {
      exit(0);
    });
  }

  void stopF() {
    if (setter) {
      checkerStopSocket();

      setState(() {
        status = "stopped checking";
        setter = false;
      });
    } else {
      setState(() {
        checkerStartSocket(number);

        status = "restart";
        setter = true;
        postUrl = "";
      });
    }

    if (immaz.isNotEmpty) {
      wallpape(immaz.first.path);
    } else {
      wallpape("${folder.path}\\data\\flutter_assets\\image\\default.jpg");
    }
  }

  void webImage() {
    var md5 = postUrl.toString().split('/')[6];
    md5 = md5.split('.')[0];
    if (postUrl != "null" && postUrl != "") {
      launchUrl(Uri.parse("https://e621.net/posts?tags=md5%3A$md5"));
    }
  }

  void myLink() {
    launchUrl(Uri.parse("$site/links"));
  }

  void webSetter() {
    if (setBy != "null" && setBy != "" && setBy != "Anonimous") {
      launchUrl(Uri.parse("$site/users/$setBy"));
    }
  }

  String? getWallpaperStyle() {
    var da = CURRENT_USER
        .open("Control Panel\\Desktop")
        .getString('WallpaperStyle');
    return da;
  }

  Widget stoppe() {
    if (setter) {
      return FilledButton(
        onPressed: () {
          stopF();
        },
        child: const Text("Stop"),
      );
    } else {
      return FilledButton(
        onPressed: () {
          stopF();
        },
        child: const Text("Restart"),
      );
    }
  }

  Widget imagge() {
    if (!setNumber) {
      if (postUrl == '' && number != "0") {
        return const Expanded(
          child: ColoredBox(color: Color.fromARGB(255, 36, 36, 36)),
        );
      } else if (isNsfw && number != "0" && File(tempImage).existsSync()) {
        return Expanded(child: Image.file(File(tempImage)));
      } else {
        return const Expanded(
          child: ColoredBox(color: Color.fromARGB(255, 36, 36, 36)),
        );
      }
    } else {
      return settingsWidget();
    }
  }

  Widget settingsWidget() {
    return Column(
      children: [
        TextField(
          controller: siteController,
          decoration: const InputDecoration(
            labelText: "Insert the wt instance",
            icon: Icon(Icons.desktop_windows),
          ),
        ),
        TextField(
          controller: numberController,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: const InputDecoration(
            labelText: "Insert your link number",
            icon: Icon(Icons.desktop_windows),
          ),
        ),
        SwitchListTile(
          title: const Text("Download images"),
          secondary: const Icon(Icons.download),
          value: download,
          onChanged: (bool newValue) {
            setState(() {
              download = newValue;
            });
          },
        ),
        ElevatedButton(
          child: const Text('Save'),
          onPressed: () {
            setNumber = false;
            if (numberController.text.isNotEmpty) {
              number = numberController.text;
            }
            if (siteController.text.isNotEmpty) {
              number = numberController.text;
            }
            saveN();
          },
        ),
      ],
    );
  }

  Future<void> saveN() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString("number", numberController.text);
    prefs.setString("site", siteController.text);
    prefs.setBool("download", download);

    setState(() {
      status = "Starting";
    });
    checkerStopSocket();
    checkerStartSocket(number);
  }

  void cropF() {
    final hkcu = CURRENT_USER;
    const subkeyName = 'Control Panel\\Desktop';
    final subkey = hkcu.create(subkeyName);
    subkey.setValue('WallpaperStyle', RegistryValue.string("6"));
    status = "Setting Crop";
    wallpape(tempImage);
    colorsIconsA = true;
    setState(() {});
  }

  void fitF() {
    final hkcu = CURRENT_USER;
    const subkeyName = 'Control Panel\\Desktop';
    final subkey = hkcu.create(subkeyName);
    subkey.setValue('WallpaperStyle', RegistryValue.string("10"));
    wallpape(tempImage);
    status = "Setting Fit";
    colorsIconsA = false;
    setState(() {});
  }

  Widget fitCrop() {
    if (colorsIconsA) {
      return Row(
        children: [
          IconButton(
            icon: const Icon(Icons.crop, color: Colors.red),
            onPressed: () {
              cropF();
            },
          ),
          IconButton(
            icon: const Icon(Icons.fit_screen, color: Colors.green),
            onPressed: () {
              fitF();
            },
          ),
        ],
      );
    } else {
      return Row(
        children: [
          IconButton(
            icon: const Icon(Icons.crop, color: Colors.green),
            onPressed: () {
              cropF();
            },
          ),
          IconButton(
            icon: const Icon(Icons.fit_screen, color: Colors.red),
            onPressed: () {
              fitF();
            },
          ),
        ],
      );
    }
  }

  void settings() {
    setNumber = true;
    setState(() {});
  }

  Future<void> loadSavedValue() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      number = prefs.getString("number")!;
    });
  }

  void checkerStartSocket(String number) async {
    var url = "www.walltaker.com";

    final channel = IOWebSocketChannel.connect(
      Uri.parse('wss://$url/cable'),
      headers: {"User-Agent": "Walltaker-Checker/"},
    );

    await channel.ready;

    final String id = jsonEncode({'channel': 'LinkChannel', 'id': number});

    channel.sink.add(jsonEncode({'command': 'subscribe', 'identifier': id}));

    _subscription = channel.stream.listen(
      (message) async {
        setState(() {
          print(message);
          status = "checking";
        });
        //print(message);
        final Map<String, dynamic> data = jsonDecode(message);

        if (data.containsKey('message') && !data.containsKey('type')) {
          postUrl = data["message"]["post_url"];
          setBy = data["message"]["set_by"];
          text = data;

          //download
          final task = DownloadTask(
            url: postUrl,
            filename: postUrl.split("/").last,
            baseDirectory: BaseDirectory.root,
            directory: "${folder.path}\\WTCheckerTemp",
          );
          await FileDownloader().download(task).whenComplete(() {
            tempImage =
                "${folder.path}\\WTCheckerTemp\\${postUrl.split("/").last}";

            if (style == "6") {
              cropF();
            } else {
              fitF();
            }
          });
          setState(() {
            setter = true;
          });
          if (download) {
            if (!Directory("${folder.path}\\WTChecker\\").existsSync()) {
              Directory(
                "${folder.path}\\WTChecker\\",
              ).createSync(recursive: true);
            }

            final task = DownloadTask(
              url: postUrl,
              filename: postUrl.split("/").last,
              baseDirectory: BaseDirectory.root,
              directory: "${folder.path}\\WTChecker",
            );
            await FileDownloader().download(task);
          }
        }
      },
      onError: (error) {
        exit(-1);
      },
    );
  }

  void checkerStopSocket() async {
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
  }

  @override
  void initState() {
    super.initState();

    loadSavedValue().then((value) {
      siteController.text = site;
      numberController.text = number;
      style = getWallpaperStyle() ?? '6';
      if (style == "10") {
        colorsIconsA = false;
      } else if (style == "6") {
        colorsIconsA = true;
      }
      setState(() {});

      checkerStartSocket(number);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Text(""),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.settings,
                    color: Color.fromARGB(255, 68, 68, 68),
                  ),
                  onPressed: () {
                    settings();
                    ();
                  },
                ),
                TextButton(
                  onPressed: () {
                    myLink();
                  },
                  child: const Row(
                    children: [Icon(Icons.dataset_linked), Text(" My links")],
                  ),
                ),
                fitCrop(),
              ],
            ),
            imagge(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () {
                    webSetter();
                  },
                  child: Text("Set by $setBy"),
                ),
                IconButton(
                  icon: const Icon(Icons.wallpaper, color: Colors.blue),
                  onPressed: () {
                    webImage();
                  },
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                stoppe(),
                FilledButton(
                  onPressed: () {
                    panicF();
                  },
                  child: const Text("Panic"),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        sfwF();
                      },
                      icon: sfw,
                    ),
                  ],
                ),
              ],
            ),
            Text(status),
          ],
        ),
      ),
    );
  }
}
