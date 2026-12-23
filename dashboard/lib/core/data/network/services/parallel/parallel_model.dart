import '../../result/result.dart';

class ParallelModel {
  ParallelModel({required this.service, required this.name});
  final Future<FinalResult> service;
  final String name;
}
