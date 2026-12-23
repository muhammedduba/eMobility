import 'dart:convert';

class ScooterQrModel {
  String scooterName;
  String password;
  String macAdress;
  ScooterQrModel(this.scooterName, this.macAdress, this.password);

  Map<String, dynamic> toMap() {
    return {
      'scooterName': scooterName,
      'password': password,
      'macAdress': macAdress,
    };
  }

  factory ScooterQrModel.fromMap(Map<String, dynamic> map) {
    return ScooterQrModel(
      map['scooterName'] ?? '',
      map['password'] ?? '',
      map['macAdress'] ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory ScooterQrModel.fromJson(String source) =>
      ScooterQrModel.fromMap(json.decode(source));
}
