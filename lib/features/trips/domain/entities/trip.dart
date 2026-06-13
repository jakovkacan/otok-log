import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

class Trip extends Equatable {
  const Trip({
    required this.id,
    required this.name,
    this.description,
    this.startDate,
    this.endDate,
    this.islandIds = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? description;
  final DateTime? startDate;
  final DateTime? endDate;
  final List<String> islandIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Trip.create({
    required String name,
    String? description,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final now = DateTime.now();
    return Trip(
      id: const Uuid().v4(),
      name: name,
      description: description,
      startDate: startDate,
      endDate: endDate,
      islandIds: const [],
      createdAt: now,
      updatedAt: now,
    );
  }

  factory Trip.fromFirestore(String id, Map<String, dynamic> data) {
    return Trip(
      id: id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String?,
      startDate: (data['startDate'] as Timestamp?)?.toDate(),
      endDate: (data['endDate'] as Timestamp?)?.toDate(),
      islandIds: List<String>.from(data['islandIds'] ?? []),
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt:
          (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'description': description,
    'startDate':
        startDate != null ? Timestamp.fromDate(startDate!) : null,
    'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
    'islandIds': islandIds,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };

  Trip copyWith({
    String? name,
    String? description,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? islandIds,
    DateTime? updatedAt,
  }) {
    return Trip(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      islandIds: islandIds ?? this.islandIds,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    startDate,
    endDate,
    islandIds,
    createdAt,
    updatedAt,
  ];
}
