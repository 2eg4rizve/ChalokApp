typedef Json = Map<String, dynamic>;

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
    this.image,
    this.garageId,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String phone;
  final String? image;
  final String? garageId;

  factory AppUser.fromJson(Json json) => AppUser(
        id: '${json['id'] ?? ''}',
        name: '${json['name'] ?? 'ব্যবহারকারী'}',
        email: '${json['email'] ?? ''}',
        role: '${json['role'] ?? 'USER'}',
        phone: '${json['phone'] ?? ''}',
        image: json['image'] as String?,
        garageId: json['garageId'] as String?,
      );
}

class PendingRequest {
  const PendingRequest({
    required this.id,
    required this.method,
    required this.path,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String method;
  final String path;
  final Json body;
  final DateTime createdAt;

  factory PendingRequest.fromJson(Json json) => PendingRequest(
        id: '${json['id']}',
        method: '${json['method']}',
        path: '${json['path']}',
        body: Map<String, dynamic>.from(json['body'] as Map? ?? const {}),
        createdAt: DateTime.tryParse('${json['createdAt']}') ?? DateTime.now(),
      );

  Json toJson() => {
        'id': id,
        'method': method,
        'path': path,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
      };
}

