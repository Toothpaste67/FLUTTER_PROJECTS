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
  String currentImage = 'images/wanyu.jpg';
  String currentTitle = "Welcome to Wanyu Hehe's Profile!";
  String currentDescription = 'BSIT Student • Liceo de Cagayan University';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Student Profile App"),
        leading: IconButton(
          icon: const Icon(Icons.home),
          onPressed: () {
            setState(() {
              currentImage = 'images/wanyu.jpg';
              currentTitle = "Welcome to Wanyu Hehe's Profile!";
              currentDescription = 'BSIT Student • Liceo de Cagayan University';
            });
            showSnackbar("Welcome to Wanyu Hehe's Profile!");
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

            // SQUARE PROFILE IMAGE
            Image.asset(
              currentImage,
              width: 540,
              height: 540,
              fit: BoxFit.cover,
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

            // ROW OF 3 BUTTONS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // BUTTON 1: OUTLINED
                OutlinedButton(
                  onPressed: () {
                    setState(() {
                      currentImage = 'images/wanyu.jpg';
                      currentTitle = 'About Me';
                      currentDescription =
                          '19 years old • Aspiring Mobile App Developer';
                    });
                    showSnackbar("About Me");
                  },
                  child: const Text("About Me"),
                ),

                // BUTTON 2: ELEVATED
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      currentImage = 'images/wanyu.jpg';
                      currentTitle = 'My Hobbies';
                      currentDescription =
                          'Sleeping, Gaming, and Cafe Hopping';
                    });
                    showSnackbar("Hobbies");
                  },
                  child: const Text("Hobbies"),
                ),

                // BUTTON 3: TEXT
                TextButton(
                  onPressed: () {
                    setState(() {
                      currentImage = 'images/wanyu.jpg';
                      currentTitle = 'My Favorites';
                      currentDescription =
                          'Letche Flan, Manhwa & Manga, and Late Night Drinking';
                    });
                    showSnackbar("Favorites");
                  },
                  child: const Text("Favorites"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}