import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const ApiLabApp());
}

class ApiLabApp extends StatelessWidget {
  const ApiLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PCST Laboratory 5',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const ApiExample(),
    );
  }
}

// 1. Data Model
class Post {
  final int id;
  final String title;
  final String body;

  Post({required this.id, required this.title, required this.body});

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: json['id'] ?? 0,
      title: json['title'] ?? 'No Title',
      body: json['body'] ?? 'No Body',
    );
  }
}

class ApiExample extends StatefulWidget {
  const ApiExample({super.key});

  @override
  State<ApiExample> createState() => _ApiExampleState();
}

class _ApiExampleState extends State<ApiExample> {
  // We use a late variable for our Future
  late Future<List<Post>> _postFuture;

  @override
  void initState() {
    super.initState();
    // Initial data load
    _postFuture = fetchPosts();
  }

  // 2. The Fetching Logic
  Future<List<Post>> fetchPosts() async {
    try {
      final response = await http.get(
        Uri.parse('https://dummyjson.com/posts'),
        // ADD THESE HEADERS
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          // This tells the server you are a browser/mobile app, not a bot
          'User-Agent': 'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        Map<String, dynamic> data = json.decode(response.body);
        List jsonResponse = data['posts'];
        return jsonResponse.map((data) => Post.fromJson(data)).toList();
      } else if (response.statusCode == 403) {
        throw Exception('Error 403: Access Forbidden. The server blocked this device.');
      } else {
        throw Exception('Server Error: ${response.statusCode}');
      }
    } on SocketException {
      throw Exception('No Internet connection.');
    } catch (e) {
      throw Exception('Failed to load posts: $e');
    }
  }

  // 3. The Correct way to Refresh/Retry
  void _retry() {
    setState(() {
      // Re-assign the future to trigger FutureBuilder to reload
      _postFuture = fetchPosts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PCST API Integration'),
        centerTitle: true,
        backgroundColor: Colors.indigo[100],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _retry(),
        child: FutureBuilder<List<Post>>(
          future: _postFuture,
          builder: (context, snapshot) {
            // Check connection state
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            } 
            
            // Check for errors (like the "Failed to connect" error)
            else if (snapshot.hasError) {
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Container(
                  height: MediaQuery.of(context).size.height * 0.7,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.cloud_off, size: 80, color: Colors.redAccent),
                      const SizedBox(height: 20),
                      Text(
                        'Oops!',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 30),
                      ElevatedButton.icon(
                        onPressed: _retry,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            } 
            
            // If data arrived successfully
            else if (snapshot.hasData) {
              final posts = snapshot.data!;
              return ListView.builder(
                itemCount: posts.length,
                itemBuilder: (context, index) {
                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.indigo,
                        child: Text(
                          '${posts[index].id}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      title: Text(
                        posts[index].title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        posts[index].body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  );
                },
              );
            }

            return const Center(child: Text('No data found.'));
          },
        ),
      ),
    );
  }
}