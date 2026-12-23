import 'dart:convert';

class ScooterQrModel {
  String url;
  String organization;
  String mac;
  String serialNumber;
  ScooterQrModel(this.url, this.mac, this.organization,this.serialNumber);

  Map<String, dynamic> toMap() {
    return {
      'url': url,
      'orginization': organization,
      'serialNumber': serialNumber,
      'mac': mac,
    };
  }

  factory ScooterQrModel.fromMap(Map<String, dynamic> map) {
    return ScooterQrModel(
      map['url'] ?? '',
      map['mac'] ?? '',
      map['orginization'] ?? '',
      map['serialNumber'] ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory ScooterQrModel.fromJson(String source) =>
      ScooterQrModel.fromMap(json.decode(source));
}
