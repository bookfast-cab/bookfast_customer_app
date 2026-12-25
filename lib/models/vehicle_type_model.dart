class VehicleTypeModel {
  int? id;
  String? vehicleType;
  int? status;

  VehicleTypeModel({
    this.id,
    this.vehicleType,
    this.status,
  });

  factory VehicleTypeModel.fromJson(Map<String, dynamic> json) {
    int? parsedId;
    if (json['id'] is int) {
      parsedId = json['id'];
    } else if (json['id'] != null) {
      parsedId = int.tryParse(json['id'].toString());
    }

    int? parsedStatus;
    if (json['status'] is int) {
      parsedStatus = json['status'];
    } else if (json['status'] is bool) {
      parsedStatus = json['status'] ? 1 : 0;
    } else if (json['status'] != null) {
      parsedStatus = int.tryParse(json['status'].toString());
    }

    return VehicleTypeModel(
      id: parsedId,
      vehicleType: json['vehicle_type'] ?? json['vehicleType'] ?? json['name']?.toString(),
      status: parsedStatus,
    );
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "vehicle_type": vehicleType,
    "status": status,
  };
}

