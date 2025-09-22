import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    print('🔥 Firebase inicializado correctamente');
  } catch (e) {
    print('❌ Error inicializando Firebase: $e');
  }

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AppPush',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? fcmToken;
  List<RemoteMessage> messages = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    initializeNotifications();

    NotificationService.subscribeToTopic('general');
  }

  Future<void> initializeNotifications() async {
    try {
      // Inicializar el servicio de notificaciones
      await NotificationService.initialize(context);

      // Obtener el token FCM
      fcmToken = await NotificationService.getToken();

      // Configurar callback para nuevos mensajes
      NotificationService.onMessageReceived = (RemoteMessage message) {
        setState(() {
          messages = List.from(NotificationService.receivedMessages);
        });
      };

      setState(() {
        isLoading = false;
        messages = List.from(NotificationService.receivedMessages);
      });
    } catch (e) {
      print('❌ Error inicializando notificaciones: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> refreshToken() async {
    setState(() {
      isLoading = true;
    });

    fcmToken = await NotificationService.getToken();

    setState(() {
      isLoading = false;
    });
  }

  void clearMessages() {
    NotificationService.clearMessages();
    setState(() {
      messages.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('AppPush - Push Notifications'),
        backgroundColor: Colors.blue,
        elevation: 4,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: refreshToken,
          ),
          IconButton(
            icon: Icon(Icons.clear_all),
            onPressed: clearMessages,
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Estado de Firebase
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green, size: 24),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Firebase configurado correctamente',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 16),

            // Token FCM
            Text(
              'Token FCM:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: isLoading
                  ? Row(
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Text('Obteniendo token...'),
                      ],
                    )
                  : SelectableText(
                      fcmToken ?? 'Error obteniendo token',
                      style: TextStyle(fontSize: 11, fontFamily: 'monospace'),
                    ),
            ),

            SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: isLoading ? null : refreshToken,
                  icon: Icon(Icons.refresh),
                  label: Text('Refrescar Token'),
                ),
                SizedBox(width: 8),
                if (fcmToken != null)
                  ElevatedButton.icon(
                    onPressed: () {
                      // Copiar al portapapeles (requiere clipboard package)
                      showSnackBar(
                          'Token copiado para usar en Firebase Console');
                    },
                    icon: Icon(Icons.copy),
                    label: Text('Copiar'),
                  ),
              ],
            ),

            SizedBox(height: 24),

            // Lista de mensajes
            Row(
              children: [
                Text(
                  'Notificaciones recibidas (${messages.length}):',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Spacer(),
                if (messages.isNotEmpty)
                  TextButton(
                    onPressed: clearMessages,
                    child: Text('Limpiar'),
                  ),
              ],
            ),
            SizedBox(height: 8),

            Expanded(
              child: messages.isEmpty
                  ? Card(
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.notifications_none,
                                size: 64, color: Colors.grey),
                            SizedBox(height: 16),
                            Text(
                              'No hay notificaciones aún',
                              style: TextStyle(
                                  fontSize: 16, color: Colors.grey[600]),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Envía una notificación desde Firebase Console',
                              style: TextStyle(
                                  fontSize: 14, color: Colors.grey[500]),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        return Card(
                          margin: EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.blue,
                              child: Icon(Icons.notifications,
                                  color: Colors.white),
                            ),
                            title: Text(
                              message.notification?.title ?? 'Sin título',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (message.notification?.body != null)
                                  Text(message.notification!.body!),
                                if (message.data.isNotEmpty)
                                  Text(
                                    'Data: ${message.data}',
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.grey),
                                  ),
                              ],
                            ),
                            trailing: Text(
                              'Ahora',
                              style:
                                  TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ),
                        );
                      },
                    ),
            ),

            SizedBox(height: 16),

            // Instrucciones
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info, color: Colors.blue),
                        SizedBox(width: 8),
                        Text(
                          'Instrucciones',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: Colors.blue),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text('1. Copia el token FCM de arriba'),
                    Text('2. Ve a Firebase Console > Cloud Messaging'),
                    Text('3. Envía un mensaje de prueba con el token'),
                    Text('4. ¡Disfruta tus notificaciones!'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: Duration(seconds: 2),
      ),
    );
  }
}
