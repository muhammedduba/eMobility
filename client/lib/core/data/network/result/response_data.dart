class ResponseData {
  ResponseData({this.data});

  dynamic data;

  ResponseData.fromJson(Map<String, dynamic> json) {
    data = json;
  }

  ResponseData.setData(dynamic json) {
    data = json;
  }
}
