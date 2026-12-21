import 'package:flutter/material.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool isStarted = false;

  String currentImage = 'images/pbb_intro.jpg';
  String currentTitle = 'Welcome to PBB 3.0';
  String currentDescription =
      'Meet the newest housemates inside Bahay ni Kuya!';

  // METHOD 1: SPACER
  Widget spacerV(double h) {
    return SizedBox(height: h);
  }

  // METHOD 2: SHOW SNACKBAR
  void showSnackbar(String msg) {
    SnackBar sb = SnackBar(
      content: Text(msg),
      backgroundColor: Colors.blue,
    );
    ScaffoldMessenger.of(context).showSnackBar(sb);
  }

  // METHOD 3: RETURN TO INTRO SCREEN
  void resetToIntro() {
    setState(() {
      isStarted = false;
      currentImage = 'images/pbb_intro.jpg';
      currentTitle = 'Welcome to PBB 3.0';
      currentDescription = 'Meet the newest housemates sa Bahay ni Kuya!';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Pinoy Big Brother 3.0"),
        leading: IconButton(
          icon: const Icon(Icons.home),
          onPressed: () {
            resetToIntro();
            showSnackbar("Welcome to PBB 3.0");
          },
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.access_time),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.g_mobiledata),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            spacerV(20),

            // IMAGE
            Image.asset(
              currentImage,
              width: 750,
              height: 600,
              fit: BoxFit.contain,
            ),

            spacerV(30),

            // TITLE TEXT
            Text(
              currentTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.red,
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),

            // DESCRIPTION TEXT
            Text(
              currentDescription,
              textAlign: TextAlign.center,
            ),

            spacerV(50),

            // BUTTONS SECTION
            if (!isStarted)
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    isStarted = true;
                  });
                  showSnackbar("Let's Get Started!");
                },
                child: const Text("Let's Get Started"),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  // BUTTON 1: JEO
                  OutlinedButton(
                    onPressed: () {
                      setState(() {
                        currentImage = 'images/jeo.jpg';
                        currentTitle = 'Hello, I am Jeo';
                        currentDescription =
                            'Housemate #1 • Pinoy Big Brother Collab 3.0';
                      });
                      showSnackbar("Jeo");
                    },
                    child: const Text("Jeo"),
                  ),

                  // BUTTON 2: GEHLEE
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        currentImage = 'images/gehlee.jpg';
                        currentTitle = 'Hello, I am Gehlee';
                        currentDescription =
                            'Housemate #2 • Pinoy Big Brother Collab 3.0';
                      });
                      showSnackbar("Gehlee");
                    },
                    child: const Text("Gehlee"),
                  ),

                  // BUTTON 3: PRIMO
                  TextButton(
                    onPressed: () {
                      setState(() {
                        currentImage = 'images/primo.jpg';
                        currentTitle = 'Hello, I am Primo';
                        currentDescription =
                            'Housemate #3 • Pinoy Big Brother Collab 3.0';
                      });
                      showSnackbar("Primo");
                    },
                    child: const Text("Primo"),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}