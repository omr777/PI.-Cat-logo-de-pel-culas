import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'firebase_options.dart'; // Generado por flutterfire configure

// ------------------------------------------------------------------
// 1. INICIALIZACIÓN
// ------------------------------------------------------------------
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const CineFlutterApp());
}

class CineFlutterApp extends StatelessWidget {
  const CineFlutterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CineFlutter',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),
      debugShowCheckedModeBanner: false,
      home: const AuthGate(), // Decidimos qué pantalla mostrar
    );
  }
}

// ------------------------------------------------------------------
// 2. GESTIÓN DE AUTENTICACIÓN (AuthGate)
// ------------------------------------------------------------------
// Este widget escucha si hay un usuario logueado.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Si no hay usuario, mandamos a Login
        if (!snapshot.hasData) {
          return const LoginScreen();
        }
        // Si hay usuario, mandamos al Catálogo
        return const CatalogScreen();
      },
    );
  }
}

// ------------------------------------------------------------------
// 3. PANTALLA DE INICIO / LOGIN / REGISTRO
// ------------------------------------------------------------------
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLogin = true; // Alternar entre Login y Registro
  String? _errorMessage;

  Future<void> _authenticate() async {
    try {
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
      } else {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _errorMessage = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Imagen de fondo (Requisito de diseño)
          Image.network(
            'https://images.pexels.com/photos/7991579/pexels-photo-7991579.jpeg',
            fit: BoxFit.cover,
            color: Colors.black54,
            colorBlendMode: BlendMode.darken,
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Card(
                elevation: 8,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '¡Bienvenido a CineFlutter!',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _emailCtrl,
                        decoration: const InputDecoration(labelText: 'Correo Electrónico', prefixIcon: Icon(Icons.email)),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _passCtrl,
                        decoration: const InputDecoration(labelText: 'Contraseña', prefixIcon: Icon(Icons.lock)),
                        obscureText: true,
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 10),
                        Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                      ],
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _authenticate,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 45),
                          backgroundColor: Colors.indigo,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(_isLogin ? 'Ingresar' : 'Registrarse'),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _isLogin = !_isLogin),
                        child: Text(_isLogin ? '¿No tienes cuenta? Regístrate' : '¿Ya tienes cuenta? Ingresa'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------
// 4. PANTALLA DE CATÁLOGO
// ------------------------------------------------------------------
class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  // Requisito: Menú superior (AppBar)
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo de Películas'),
        actions: [
          // Botón para ir a Administración
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Administración',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminScreen())),
          ),
          // Botón para Salir
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      // Requisito: Visualizar catálogo de BD
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('peliculas').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Error al cargar'));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No hay películas. Ve a Admin para agregar una.'));
          }

          return GridView.builder(
            padding: const EdgeInsets.all(10),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // 2 columnas
              childAspectRatio: 0.7, // Proporción de póster
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              // Requisito: Mostrar Título e Imagen de referencia
              return GestureDetector(
                onTap: () {
                  // Ir a Detalle
                  Navigator.push(context, MaterialPageRoute(builder: (_) => MovieDetailScreen(data: data)));
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: GridTile(
                    footer: GridTileBar(
                      backgroundColor: Colors.black54,
                      title: Text(data['titulo'] ?? 'Sin título', textAlign: TextAlign.center),
                    ),
                    child: Image.network(
                      data['imagen'] ?? 'https://placehold.co/400x600?text=No+Image',
                      fit: BoxFit.cover,
                      errorBuilder: (c, o, s) => const Icon(Icons.movie, size: 50),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ------------------------------------------------------------------
// 5. PANTALLA DE DETALLE
// ------------------------------------------------------------------
class MovieDetailScreen extends StatelessWidget {
  final Map<String, dynamic> data;

  const MovieDetailScreen({super.key, required this.data});

  // Requisito: Solicitud HTTP (Dato extra)
  Future<String> fetchRandomFact() async {
    // API pública simple para cumplir el requisito de "Solicitudes HTTP"
    try {
      final response = await http.get(Uri.parse('https://uselessfacts.jsph.pl/api/v2/facts/random'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body)['text'];
      }
    } catch (e) {
      return "No se pudo cargar el dato curioso.";
    }
    return "Disfruta la película.";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(data['titulo'] ?? 'Detalle')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Requisito: Imagen
            Image.network(
              data['imagen'] ?? '',
              height: 300,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 300, color: Colors.grey, child: const Icon(Icons.broken_image, size: 100),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Requisito: Visualizar todas las características
                  Text(data['titulo'] ?? '', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Chip(label: Text(data['anio'] ?? 'N/A'), avatar: const Icon(Icons.calendar_today, size: 16)),
                      const SizedBox(width: 10),
                      Chip(label: Text(data['genero'] ?? 'N/A'), avatar: const Icon(Icons.category, size: 16)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Director: ${data['director'] ?? 'Desconocido'}', style: const TextStyle(fontSize: 18, fontStyle: FontStyle.italic)),
                  const SizedBox(height: 20),
                  const Text('Sinopsis:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(data['sinopsis'] ?? 'No hay descripción disponible.', style: const TextStyle(fontSize: 16)),
                  
                  const Divider(height: 40),
                  
                  // Requisito: Uso de HTTP
                  const Text("Dato Curioso (vía HTTP):", style: TextStyle(fontWeight: FontWeight.bold)),
                  FutureBuilder<String>(
                    future: fetchRandomFact(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Text("Cargando dato...");
                      return Text(snapshot.data!, style: const TextStyle(color: Colors.grey));
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------
// 6. PANTALLA DE ADMINISTRACIÓN (Alta y Baja)
// ------------------------------------------------------------------
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  // Controladores para el formulario
  final _tituloCtrl = TextEditingController();
  final _anioCtrl = TextEditingController();
  final _directorCtrl = TextEditingController();
  final _generoCtrl = TextEditingController();
  final _sinopsisCtrl = TextEditingController();
  final _imagenCtrl = TextEditingController();

  // Función para DAR DE ALTA (Guardar en BD)
  Future<void> _agregarPelicula() async {
    if (_tituloCtrl.text.isEmpty) return;

    await FirebaseFirestore.instance.collection('peliculas').add({
      'titulo': _tituloCtrl.text,
      'anio': _anioCtrl.text,
      'director': _directorCtrl.text,
      'genero': _generoCtrl.text,
      'sinopsis': _sinopsisCtrl.text,
      'imagen': _imagenCtrl.text, // Guardamos la URL de la imagen
      'created_at': FieldValue.serverTimestamp(),
    });

    // Limpiar campos
    _tituloCtrl.clear();
    _anioCtrl.clear();
    _directorCtrl.clear();
    _generoCtrl.clear();
    _sinopsisCtrl.clear();
    _imagenCtrl.clear();

    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Película Agregada')));
  }

  // Función para DAR DE BAJA (Borrar de BD)
  Future<void> _borrarPelicula(String id) async {
    await FirebaseFirestore.instance.collection('peliculas').doc(id).delete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Administración')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Alta de Película', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            // Requisito: Formulario con todos los campos
            TextField(controller: _tituloCtrl, decoration: const InputDecoration(labelText: 'Título')),
            Row(children: [
              Expanded(child: TextField(controller: _anioCtrl, decoration: const InputDecoration(labelText: 'Año'), keyboardType: TextInputType.number)),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: _generoCtrl, decoration: const InputDecoration(labelText: 'Género'))),
            ]),
            TextField(controller: _directorCtrl, decoration: const InputDecoration(labelText: 'Director')),
            TextField(controller: _imagenCtrl, decoration: const InputDecoration(labelText: 'URL de Imagen (http...)')),
            TextField(controller: _sinopsisCtrl, decoration: const InputDecoration(labelText: 'Sinopsis'), maxLines: 3),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Guardar Película'),
              onPressed: _agregarPelicula,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            ),
            
            const Divider(height: 40, thickness: 2),
            
            const Text('Baja de Película (Lista actual)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            // Lista pequeña para administrar (borrar)
            SizedBox(
              height: 300,
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('peliculas').orderBy('created_at', descending: true).snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const CircularProgressIndicator();
                  return ListView(
                    children: snapshot.data!.docs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return ListTile(
                        leading: Image.network(data['imagen'] ?? '', width: 40, errorBuilder: (c,o,s)=>const Icon(Icons.movie)),
                        title: Text(data['titulo'] ?? '---'),
                        subtitle: Text(data['director'] ?? ''),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _borrarPelicula(doc.id), // Requisito: Dar de baja
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}