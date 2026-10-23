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
    return VehicleTypeModel(
      id: json['id'],
      vehicleType: json['vehicle_type'],
      status: json['status'],
    );
  }
}

