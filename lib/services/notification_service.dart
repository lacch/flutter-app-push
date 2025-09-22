import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

// Función global para manejar mensajes en segundo plano
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('🔥 Handling background message: ${message.messageId}');
}

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static BuildContext? _context;

  // Lista para almacenar notificaciones recibidas
  static List<RemoteMessage> receivedMessages = [];
  static Function(RemoteMessage)? onMessageReceived;

  static Future<void> initialize(BuildContext context) async {
    _context = context;

    // Configurar el handler para mensajes en background
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Solicitar permisos
    await requestPermissions();

    // Configurar listeners
    setupListeners();

    // Manejar mensaje inicial si la app fue abierta por una notificación
    await handleInitialMessage();
  }

  static Future<void> requestPermissions() async {
    try {
      NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        print('✅ Permisos de notificación concedidos');
      } else if (settings.authorizationStatus ==
          AuthorizationStatus.provisional) {
        print('⚠️ Permisos provisionales concedidos');
      } else {
        print('❌ Permisos de notificación denegados');
      }
    } catch (e) {
      print('❌ Error solicitando permisos: $e');
    }
  }

  static Future<String?> getToken() async {
    try {
      String? token = await _messaging.getToken();
      print('🔑 FCM Token: $token');
      return token;
    } catch (e) {
      print('❌ Error obteniendo token: $e');
      return null;
    }
  }

  static void setupListeners() {
    // Manejar mensajes cuando la app está en primer plano
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('📱 Mensaje recibido en primer plano');
      print('Título: ${message.notification?.title}');
      print('Cuerpo: ${message.notification?.body}');

      receivedMessages.add(message);

      // Notificar a la UI
      if (onMessageReceived != null) {
        onMessageReceived!(message);
      }

      // Mostrar diálogo si hay contexto disponible
      _showInAppNotification(message);
    });

    // Manejar cuando la app es abierta desde una notificación
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('📱 App abierta desde notificación');
      print('Data: ${message.data}');

      receivedMessages.add(message);

      // Aquí puedes navegar a una pantalla específica
      _handleNotificationTap(message);
    });
  }

  static Future<void> handleInitialMessage() async {
    try {
      RemoteMessage? initialMessage = await _messaging.getInitialMessage();

      if (initialMessage != null) {
        print('📱 App lanzada desde notificación');
        print('Data: ${initialMessage.data}');

        receivedMessages.add(initialMessage);
        _handleNotificationTap(initialMessage);
      }
    } catch (e) {
      print('❌ Error manejando mensaje inicial: $e');
    }
  }

  static void _showInAppNotification(RemoteMessage message) {
    if (_context != null) {
      try {
        showDialog(
          context: _context!,
          builder: (context) => AlertDialog(
            title: Text(message.notification?.title ?? 'Nueva notificación'),
            content: Text(message.notification?.body ??
                'Has recibido una nueva notificación'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: Text('Cerrar'),
              ),
              if (message.data.isNotEmpty)
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _handleNotificationTap(message);
                  },
                  child: Text('Ver más'),
                ),
            ],
          ),
        );
      } catch (e) {
        print('❌ Error mostrando diálogo: $e');
      }
    }
  }

  static void _handleNotificationTap(RemoteMessage message) {
    print('🔗 Manejando tap en notificación');

    // Aquí puedes agregar lógica de navegación
    if (message.data.containsKey('screen')) {
      String screen = message.data['screen'];
      print('Navegar a: $screen');

      // Ejemplo de navegación
      // Navigator.pushNamed(_context!, screen);
    }
  }

  // Suscribirse a un topic
  static Future<void> subscribeToTopic(String topic) async {
    try {
      await _messaging.subscribeToTopic(topic);
      print('✅ Suscrito al tema: $topic');
    } catch (e) {
      print('❌ Error suscribiendo a tema $topic: $e');
    }
  }

  // Desuscribirse de un topic
  static Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _messaging.unsubscribeFromTopic(topic);
      print('✅ Desuscrito del tema: $topic');
    } catch (e) {
      print('❌ Error desuscribiendo del tema $topic: $e');
    }
  }

  static void clearMessages() {
    receivedMessages.clear();
  }
}
