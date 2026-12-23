class ClientModel {
  ClientModel({this.userId, this.username, this.firstName, this.lastName, this.userRole, this.token});

  int? userId;
  String? username;
  String? firstName;
  String? lastName;
  int? userRole;
  String? token;

  String get displayName {
    final n = '${firstName ?? ''} ${lastName ?? ''}'.trim();
    return n.isEmpty ? (username ?? '') : n;
  }

  ClientModel.fromJson(Map<String, dynamic> json) {
    userId = (json['userId'] as num?)?.toInt();
    username = json['username'] as String?;
    firstName = json['firstName'] as String?;
    lastName = json['lastName'] as String?;
    userRole = (json['userRole'] as num?)?.toInt();
    token = json['token'] as String?;
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'username': username,
        'firstName': firstName,
        'lastName': lastName,
        'userRole': userRole,
        'token': token,
      };
}
