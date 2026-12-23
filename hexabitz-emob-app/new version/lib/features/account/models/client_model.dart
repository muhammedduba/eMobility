class ClientModel {
  int? userId;
  String? username;
  String? firstName;
  String? lastName;
  int? userRole;
  String? token;

  ClientModel({this.username, this.userRole, this.token, this.userId});

  ClientModel.fromJson(Map<String, dynamic> json) {
    userId = json['userId'];
    username = json['username'];
    firstName = json['firstName'];
    lastName = json['lastName'];
    userRole = json['userRole'];
    token = json['token'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['userId'] = userId;
    data['username'] = username;
    data['firstName'] = firstName;
    data['lastName'] = lastName;
    data['userRole'] = userRole;
    data['token'] = token;
    return data;
  }
}
