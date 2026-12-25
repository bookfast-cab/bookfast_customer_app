import 'dart:convert';

WalletModel walletModelFromJson(String str) =>
    WalletModel.fromJson(json.decode(str));

String walletModelToJson(WalletModel data) => json.encode(data.toJson());

class WalletModel {
  bool? success;
  String? message;
  WalletData? data;

  WalletModel({
    this.success,
    this.message,
    this.data,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    dynamic rawData = json["data"] ?? json["result"] ?? json;
    Map<String, dynamic> dataMap = {};
    if (rawData is Map<String, dynamic>) {
      dataMap = rawData;
    }

    return WalletModel(
      success: json["success"] is bool
          ? json["success"]
          : (json["success"] == 1 ||
              json["success"] == "1" ||
              json["status"] == true ||
              json["status"] == 1),
      message: json["message"]?.toString(),
      data: WalletData.fromJson(dataMap),
    );
  }

  Map<String, dynamic> toJson() => {
        "success": success,
        "message": message,
        "data": data?.toJson(),
      };
}

class WalletData {
  double walletBalance;
  int totalRecords;
  int totalPages;
  int currentPage;
  List<WalletTransaction> transactions;

  WalletData({
    this.walletBalance = 0.0,
    this.totalRecords = 0,
    this.totalPages = 1,
    this.currentPage = 1,
    this.transactions = const [],
  });

  factory WalletData.fromJson(Map<String, dynamic> json) {
    dynamic rawBal = json["walletBalance"] ?? json["walletAmount"] ?? json["balance"] ?? json["wallet"] ?? 0;
    double parsedBal = 0.0;
    if (rawBal is num) {
      parsedBal = rawBal.toDouble();
    } else if (rawBal is String) {
      parsedBal = double.tryParse(rawBal) ?? 0.0;
    }

    List<WalletTransaction> txList = [];
    dynamic rawList = json["transactions"] ?? json["rows"] ?? json["history"] ?? [];
    if (rawList is List) {
      for (var item in rawList) {
        if (item is Map<String, dynamic>) {
          txList.add(WalletTransaction.fromJson(item));
        } else if (item is Map) {
          txList.add(WalletTransaction.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return WalletData(
      walletBalance: parsedBal,
      totalRecords: int.tryParse(json["totalRecords"]?.toString() ?? "0") ?? txList.length,
      totalPages: int.tryParse(json["totalPages"]?.toString() ?? "1") ?? 1,
      currentPage: int.tryParse(json["currentPage"]?.toString() ?? "1") ?? 1,
      transactions: txList,
    );
  }

  Map<String, dynamic> toJson() => {
        "walletBalance": walletBalance,
        "totalRecords": totalRecords,
        "totalPages": totalPages,
        "currentPage": currentPage,
        "transactions": transactions.map((x) => x.toJson()).toList(),
      };
}

class WalletTransaction {
  dynamic id;
  int? customerId;
  int? tripId;
  String action; // 'cr' or 'dr'
  int type; // 1: Online Recharge, 2: Trip Payment, 3: Referral Bonus, etc.
  String message;
  double amount;
  String? paymentId;
  String? orderId;
  String? receiptNo;
  String? createdAt;
  DateTime? dateTime;

  WalletTransaction({
    this.id,
    this.customerId,
    this.tripId,
    this.action = 'cr',
    this.type = 1,
    this.message = '',
    this.amount = 0.0,
    this.paymentId,
    this.orderId,
    this.receiptNo,
    this.createdAt,
    this.dateTime,
  });

  bool get isCredit => action.toLowerCase() == 'cr';

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    dynamic rawAmt = json["amount"] ?? 0;
    double parsedAmt = 0.0;
    if (rawAmt is num) {
      parsedAmt = rawAmt.toDouble();
    } else if (rawAmt is String) {
      parsedAmt = double.tryParse(rawAmt) ?? 0.0;
    }

    DateTime? parsedDate;
    String? rawDate = json["created_at"]?.toString() ?? json["createdAt"]?.toString() ?? json["date"]?.toString();
    if (rawDate != null && rawDate.isNotEmpty) {
      try {
        parsedDate = DateTime.parse(rawDate).toLocal();
      } catch (_) {}
    }

    return WalletTransaction(
      id: json["id"],
      customerId: json["customer_id"] is int ? json["customer_id"] : int.tryParse(json["customer_id"]?.toString() ?? ''),
      tripId: json["trip_id"] is int ? json["trip_id"] : int.tryParse(json["trip_id"]?.toString() ?? ''),
      action: json["action"]?.toString().toLowerCase() ?? 'cr',
      type: int.tryParse(json["type"]?.toString() ?? '1') ?? 1,
      message: json["message"]?.toString() ?? 'Wallet Transaction',
      amount: parsedAmt,
      paymentId: json["payment_id"]?.toString(),
      orderId: json["order_id"]?.toString(),
      receiptNo: json["receiptNo"]?.toString(),
      createdAt: rawDate,
      dateTime: parsedDate,
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "customer_id": customerId,
        "trip_id": tripId,
        "action": action,
        "type": type,
        "message": message,
        "amount": amount,
        "payment_id": paymentId,
        "order_id": orderId,
        "receiptNo": receiptNo,
        "created_at": createdAt,
      };
}

