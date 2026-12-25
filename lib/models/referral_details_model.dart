import 'dart:convert';

ReferralDetailsModel referralDetailsModelFromJson(String str) =>
    ReferralDetailsModel.fromJson(json.decode(str));

String referralDetailsModelToJson(ReferralDetailsModel data) =>
    json.encode(data.toJson());

class ReferralDetailsModel {
  bool? success;
  String? message;
  ReferralData? data;

  ReferralDetailsModel({
    this.success,
    this.message,
    this.data,
  });

  factory ReferralDetailsModel.fromJson(Map<String, dynamic> json) {
    dynamic rawData = json["data"] ?? json["result"] ?? json;
    Map<String, dynamic> dataMap = {};
    if (rawData is Map<String, dynamic>) {
      dataMap = rawData;
    }

    return ReferralDetailsModel(
      success: json["success"] is bool
          ? json["success"]
          : (json["success"] == 1 ||
              json["success"] == "1" ||
              json["status"] == true ||
              json["status"] == 1),
      message: json["message"]?.toString(),
      data: ReferralData.fromJson(dataMap),
    );
  }

  Map<String, dynamic> toJson() => {
        "success": success,
        "message": message,
        "data": data?.toJson(),
      };
}

class ReferralData {
  String? title;
  String? description;
  String? shareUrl;
  String? shareUrlAndroid;
  String? shareUrlIos;
  String? shareMessage;
  String? referralCode;
  dynamic rewardAmount;
  String? bannerImage;
  List<String>? howItWorks;
  String? howItWorksRaw;
  List<ReferredUser>? referrals;
  int? totalReferrals;
  dynamic totalEarned;

  ReferralData({
    this.title,
    this.description,
    this.shareUrl,
    this.shareUrlAndroid,
    this.shareUrlIos,
    this.shareMessage,
    this.referralCode,
    this.rewardAmount,
    this.bannerImage,
    this.howItWorks,
    this.howItWorksRaw,
    this.referrals,
    this.totalReferrals,
    this.totalEarned,
  });

  factory ReferralData.fromJson(Map<String, dynamic> json) {
    dynamic rawHowItWorks = json["how_it_works"] ??
        json["howItWorks"] ??
        json["how_it_work"] ??
        json["howItWork"] ??
        json["steps"] ??
        json["rules"] ??
        json["terms"];

    List<String> parsedSteps = [];
    String? rawText;

    if (rawHowItWorks is List) {
      for (var item in rawHowItWorks) {
        if (item is Map) {
          String stepText = (item["title"] ??
                  item["step"] ??
                  item["description"] ??
                  item["content"] ??
                  item.toString())
              .toString();
          if (stepText.trim().isNotEmpty) {
            parsedSteps.add(stepText.trim());
          }
        } else if (item != null) {
          String stepText = item.toString().trim();
          if (stepText.isNotEmpty) {
            parsedSteps.add(stepText);
          }
        }
      }
    } else if (rawHowItWorks is String && rawHowItWorks.trim().isNotEmpty) {
      rawText = rawHowItWorks.trim();
      final lines = rawText
          .split(RegExp(r'\r?\n'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (lines.length > 1) {
        parsedSteps = lines;
      }
    }

    // Parse Referred Users List
    dynamic rawReferrals = json["referrals"] ??
        json["referral_list"] ??
        json["referred_users"] ??
        json["referredUsers"] ??
        json["history"] ??
        json["users"];

    List<ReferredUser> parsedReferrals = [];
    if (rawReferrals is List) {
      for (var item in rawReferrals) {
        if (item is Map<String, dynamic>) {
          parsedReferrals.add(ReferredUser.fromJson(item));
        } else if (item is Map) {
          parsedReferrals
              .add(ReferredUser.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return ReferralData(
      title: json["title"] ??
          json["heading"] ??
          json["refer_title"] ??
          json["refer_friend_title"] ??
          json["sub_heading"],
      description: json["description"] ??
          json["content"] ??
          json["refer_content"] ??
          json["sub_title"] ??
          json["refer_friend_content"] ??
          json["text"],
      shareUrl: json["share_url"] ??
          json["shareUrl"] ??
          json["url"] ??
          json["referral_url"] ??
          json["referralUrl"] ??
          json["app_url"] ??
          json["link"],
      shareUrlAndroid: (json["share_url_android"] ??
              json["shareUrlAndroid"] ??
              json["android_app_link"] ??
              json["androidUrl"])
          ?.toString(),
      shareUrlIos: (json["share_url_ios"] ??
              json["shareUrlIos"] ??
              json["ios_app_link"] ??
              json["iosUrl"])
          ?.toString(),
      shareMessage: json["share_message"] ??
          json["shareMessage"] ??
          json["message"] ??
          json["share_content"] ??
          json["share_text"] ??
          json["content_message"],
      referralCode: json["referral_code"] ??
          json["referralCode"] ??
          json["code"],
      rewardAmount: json["reward_amount"] ??
          json["rewardAmount"] ??
          json["amount"] ??
          json["referral_amount"] ??
          json["bonus"],
      bannerImage: json["banner_image"] ??
          json["bannerImage"] ??
          json["image_url"] ??
          json["imageUrl"] ??
          json["image"],
      howItWorks: parsedSteps.isNotEmpty ? parsedSteps : null,
      howItWorksRaw: rawText,
      referrals: parsedReferrals,
      totalReferrals: json["total_referrals"] ??
          json["totalReferrals"] ??
          parsedReferrals.length,
      totalEarned: json["total_earned"] ??
          json["totalEarned"] ??
          json["earned_amount"],
    );
  }

  Map<String, dynamic> toJson() => {
        "title": title,
        "description": description,
        "share_url": shareUrl,
        "share_url_android": shareUrlAndroid,
        "share_url_ios": shareUrlIos,
        "share_message": shareMessage,
        "referral_code": referralCode,
        "reward_amount": rewardAmount,
        "banner_image": bannerImage,
        "how_it_works": howItWorks,
        "how_it_works_raw": howItWorksRaw,
        "referrals": referrals?.map((x) => x.toJson()).toList(),
        "total_referrals": totalReferrals,
        "total_earned": totalEarned,
      };
}

class ReferredUser {
  dynamic id;
  String? name;
  String? phoneNumber;
  String? status;
  dynamic rewardAmount;
  String? date;
  String? profilePicture;

  ReferredUser({
    this.id,
    this.name,
    this.phoneNumber,
    this.status,
    this.rewardAmount,
    this.date,
    this.profilePicture,
  });

  factory ReferredUser.fromJson(Map<String, dynamic> json) {
    String? name = json["name"] ??
        (json["first_name"] != null
            ? "${json["first_name"]} ${json["last_name"] ?? ""}".trim()
            : json["user_name"]);

    // Normalize status
    String statusStr = "Registered";
    dynamic rawStatus = json["status"] ??
        json["referral_status"] ??
        json["ride_status"];

    if (rawStatus is int) {
      if (rawStatus == 1) {
        statusStr = "Completed";
      } else if (rawStatus == 2) {
        statusStr = "Reward Credited";
      } else {
        statusStr = "Pending";
      }
    } else if (rawStatus != null && rawStatus.toString().trim().isNotEmpty) {
      statusStr = rawStatus.toString().trim();
    }

    return ReferredUser(
      id: json["id"],
      name: (name != null && name.isNotEmpty) ? name : "Bookfast User",
      phoneNumber: json["phone_number"] ??
          json["phoneNumber"] ??
          json["phone_with_code"] ??
          json["phone"],
      status: statusStr,
      rewardAmount: json["reward_amount"] ??
          json["rewardAmount"] ??
          json["amount"] ??
          json["bonus"] ??
          json["reward"],
      date: json["created_at"] ??
          json["date"] ??
          json["createdAt"] ??
          json["timestamp"],
      profilePicture: json["profile_picture"] ??
          json["profilePicture"] ??
          json["avatar"],
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "phone_number": phoneNumber,
        "status": status,
        "reward_amount": rewardAmount,
        "date": date,
        "profile_picture": profilePicture,
      };
}
