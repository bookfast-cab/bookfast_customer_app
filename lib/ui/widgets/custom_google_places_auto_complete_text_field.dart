import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_places_flutter/model/place_type.dart';
import 'package:google_places_flutter/model/prediction.dart';
import 'package:rxdart/rxdart.dart';

typedef ListItemBuilder = Widget Function(
    BuildContext context, int index, Prediction prediction);
typedef ItemClick = void Function(Prediction prediction);
typedef GetPlaceDetailswWithLatLng = void Function(Prediction prediction);

class CustomGooglePlaceAutoCompleteTextField extends StatefulWidget {
  final InputDecoration inputDecoration;
  final ItemClick? itemClick;
  final GetPlaceDetailswWithLatLng? getPlaceDetailWithLatLng;
  final bool isLatLngRequired;
  final TextStyle textStyle;
  final String googleAPIKey;
  final int debounceTime;
  final List<String>? countries;
  final TextEditingController textEditingController;
  final ListItemBuilder? itemBuilder;
  final Widget? seperatedBuilder;
  final BoxDecoration? boxDecoration;
  final bool isCrossBtnShown;
  final bool showError;
  final double? containerHorizontalPadding;
  final double? containerVerticalPadding;
  final FocusNode? focusNode;
  final PlaceType? placeType;
  final String? language;
  final TextInputAction? textInputAction;
  final VoidCallback? formSubmitCallback;
  final String? Function(String?, BuildContext)? validator;
  final double? latitude;
  final double? longitude;
  final int? radius;
  final Dio? dio;

  const CustomGooglePlaceAutoCompleteTextField({
    super.key,
    required this.textEditingController,
    required this.googleAPIKey,
    this.debounceTime = 400,
    this.inputDecoration = const InputDecoration(),
    this.itemClick,
    this.isLatLngRequired = true,
    this.textStyle = const TextStyle(),
    this.countries,
    this.getPlaceDetailWithLatLng,
    this.itemBuilder,
    this.boxDecoration,
    this.isCrossBtnShown = true,
    this.seperatedBuilder,
    this.showError = true,
    this.containerHorizontalPadding,
    this.containerVerticalPadding,
    this.focusNode,
    this.placeType,
    this.language = 'en',
    this.validator,
    this.latitude,
    this.longitude,
    this.radius,
    this.formSubmitCallback,
    this.textInputAction,
    this.dio,
  });

  @override
  State<CustomGooglePlaceAutoCompleteTextField> createState() =>
      _CustomGooglePlaceAutoCompleteTextFieldState();
}

class _CustomGooglePlaceAutoCompleteTextFieldState
    extends State<CustomGooglePlaceAutoCompleteTextField> {
  final subject = PublishSubject<String>();
  OverlayEntry? _overlayEntry;
  List<Prediction> alPredictions = [];

  final LayerLink _layerLink = LayerLink();
  bool isSearched = false;
  bool isCrossBtn = true;
  late final Dio _dio;
  CancelToken? _cancelToken = CancelToken();

  @override
  void initState() {
    super.initState();
    _dio = widget.dio ?? Dio();
    isCrossBtn = widget.textEditingController.text.isNotEmpty;
    subject.stream
        .debounceTime(Duration(milliseconds: widget.debounceTime))
        .listen(textChanged);
  }
  
Options get googleRequestOptions {
  const debugSHA1 = 'C1:22:A0:5B:3D:D1:7D:67:CC:CB:C7:4F:D3:B4:14:2C:50:18:27:1A';
  const releaseSHA1 = 'D8:91:9E:95:9A:C2:A2:CF:9C:A7:8B:5F:ED:F5:2B:66:5C:6A:9E:C1';

  return Options(
    headers: {
      'X-Android-Package': 'com.bookfast',
      'X-Android-Cert':
          (kDebugMode ? debugSHA1 : releaseSHA1)
              .replaceAll(':', ''),
    },
  );
}


  @override
  void dispose() {
    subject.close();
    _cancelToken?.cancel();
    _removeOverlaySafe();
    super.dispose();
  }

  void _removeOverlaySafe() {
    try {
      _overlayEntry?.remove();
    } catch (_) {}
    _overlayEntry = null;
  }

  void textChanged(String text) async {
    if (text.trim().isNotEmpty) {
      getLocation(text.trim());
    } else {
      alPredictions.clear();
      _removeOverlaySafe();
    }
  }

  OverlayEntry? _createOverlayEntry() {
    if (context.findRenderObject() != null) {
      RenderBox renderBox = context.findRenderObject() as RenderBox;
      var size = renderBox.size;
      return OverlayEntry(
        builder: (context) => Stack(
          children: [
            // Tap outside to dismiss suggestions overlay
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: removeOverlay,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              showWhenUnlinked: false,
              link: _layerLink,
              offset: Offset(0.0, size.height + 5.0),
              child: SizedBox(
                width: size.width,
                child: Material(
                  elevation: 6,
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.45,
                    ),
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: alPredictions.length,
                      separatorBuilder: (context, pos) =>
                          widget.seperatedBuilder ??
                          Divider(height: 1, color: Colors.grey.shade200),
                      itemBuilder: (BuildContext context, int index) {
                        return InkWell(
                          onTap: () async {
                            if (index < alPredictions.length) {
                              var selectedData = alPredictions[index];
                              if (widget.isLatLngRequired) {
                                await getPlaceDetailsFromPlaceId(selectedData);
                              }
                              widget.itemClick?.call(selectedData);
                              removeOverlay();
                            }
                          },
                          child: widget.itemBuilder != null
                              ? widget.itemBuilder!(
                                  context, index, alPredictions[index])
                              : Container(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.location_on,
                                          color: Colors.grey, size: 20),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          alPredictions[index].description ?? "",
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return null;
  }

  void removeOverlay() {
    alPredictions.clear();
    _removeOverlaySafe();
  }

  Future<void> getPlaceDetailsFromPlaceId(Prediction prediction) async {
    var url =
        "https://maps.googleapis.com/maps/api/place/details/json?placeid=${prediction.placeId}&key=${widget.googleAPIKey}";
    try {
      Response response = await _dio.get(
        url,
        options: googleRequestOptions,
      );
      Map<String, dynamic> data;
      if (response.data is Map) {
        data = Map<String, dynamic>.from(response.data as Map);
      } else if (response.data is String) {
        data = jsonDecode(response.data as String) as Map<String, dynamic>;
      } else {
        return;
      }

      final result = data['result'] as Map?;
      final geometry = result?['geometry'] as Map?;
      final location = geometry?['location'] as Map?;
      if (location != null) {
        prediction.lat = location['lat']?.toString();
        prediction.lng = location['lng']?.toString();
      }
      widget.getPlaceDetailWithLatLng?.call(prediction);
    } catch (e) {
      debugPrint("getPlaceDetailsFromPlaceId error: $e");
    }
  }

  void getLocation(String text) async {
    String apiURL =
        "https://maps.googleapis.com/maps/api/place/autocomplete/json?input=$text&key=${widget.googleAPIKey}&language=${widget.language}";

    if (widget.countries != null && widget.countries!.isNotEmpty) {
      for (int i = 0; i < widget.countries!.length; i++) {
        String country = widget.countries![i];
        if (i == 0) {
          apiURL = "$apiURL&components=country:$country";
        } else {
          apiURL = "$apiURL|country:$country";
        }
      }
    }
    if (widget.placeType != null) {
      apiURL += "&types=${widget.placeType?.apiString}";
    }

    if (widget.latitude != null &&
        widget.longitude != null &&
        widget.radius != null) {
      apiURL =
          "$apiURL&location=${widget.latitude},${widget.longitude}&radius=${widget.radius}";
    }

    if (_cancelToken?.isCancelled == false) {
      _cancelToken?.cancel();
    }
    _cancelToken = CancelToken();

    try {
      String url = apiURL;

      Response response = await _dio.get(
        url,
        cancelToken: _cancelToken,
        options: googleRequestOptions,
      );
      if (!mounted) return;

      Map<String, dynamic> map;
      if (response.data is Map) {
        map = Map<String, dynamic>.from(response.data as Map);
      } else if (response.data is String) {
        map = jsonDecode(response.data as String) as Map<String, dynamic>;
      } else {
        return;
      }

      if (map.containsKey("error_message")) {
        debugPrint("Google Places API error: ${map['error_message']}");
        return;
      }

      if (text.isEmpty) {
        alPredictions.clear();
        _removeOverlaySafe();
        return;
      }

      isSearched = false;
      alPredictions.clear();

      // Safely parse predictions without crashing on null types or unexpected formats
      if (map['predictions'] != null && map['predictions'] is List) {
        for (var v in map['predictions']) {
          if (v is Map) {
            final pMap = Map<String, dynamic>.from(v);
            List<String>? typesList;
            if (pMap['types'] != null && pMap['types'] is List) {
              typesList =
                  (pMap['types'] as List).map((e) => e.toString()).toList();
            }
            StructuredFormatting? structuredFormatting;
            if (pMap['structured_formatting'] != null &&
                pMap['structured_formatting'] is Map) {
              final sfMap = Map<String, dynamic>.from(
                  pMap['structured_formatting'] as Map);
              structuredFormatting = StructuredFormatting(
                mainText: sfMap['main_text']?.toString(),
                secondaryText: sfMap['secondary_text']?.toString(),
              );
            }
            alPredictions.add(
              Prediction(
                description: pMap['description']?.toString(),
                id: pMap['id']?.toString(),
                placeId: pMap['place_id']?.toString(),
                reference: pMap['reference']?.toString(),
                structuredFormatting: structuredFormatting,
                types: typesList,
                lat: pMap['lat']?.toString(),
                lng: pMap['lng']?.toString(),
              ),
            );
          }
        }
      }

      _removeOverlaySafe();
      if (alPredictions.isNotEmpty &&
          mounted &&
          widget.textEditingController.text.trim().isNotEmpty) {
        _overlayEntry = _createOverlayEntry();
        if (_overlayEntry != null) {
          Overlay.of(context).insert(_overlayEntry!);
        }
      }
    } catch (e) {
      if (e is! DioException || e.type != DioExceptionType.cancel) {
        debugPrint("Google Places autocomplete error: $e");
      }
    }
  }

  void clearData() {
    widget.textEditingController.clear();
    if (_cancelToken?.isCancelled == false) {
      _cancelToken?.cancel();
    }

    setState(() {
      alPredictions.clear();
      isCrossBtn = false;
    });

    _removeOverlaySafe();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: widget.containerHorizontalPadding ?? 0,
            vertical: widget.containerVerticalPadding ?? 0),
        alignment: Alignment.centerLeft,
        decoration: widget.boxDecoration ??
            BoxDecoration(
                shape: BoxShape.rectangle,
                border: Border.all(color: Colors.grey, width: 0.6),
                borderRadius: const BorderRadius.all(Radius.circular(10))),
        child: Row(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextFormField(
                decoration: widget.inputDecoration,
                style: widget.textStyle,
                controller: widget.textEditingController,
                focusNode: widget.focusNode ?? FocusNode(),
                textInputAction: widget.textInputAction ?? TextInputAction.done,
                onFieldSubmitted: (value) {
                  widget.formSubmitCallback?.call();
                },
                validator: (inputString) {
                  return widget.validator?.call(inputString, context);
                },
                onChanged: (string) {
                  subject.add(string);
                  if (widget.isCrossBtnShown) {
                    bool shouldShowCross = string.isNotEmpty;
                    if (isCrossBtn != shouldShowCross) {
                      setState(() {
                        isCrossBtn = shouldShowCross;
                      });
                    }
                  }
                },
              ),
            ),
            if (widget.isCrossBtnShown &&
                isCrossBtn &&
                widget.textEditingController.text.isNotEmpty)
              IconButton(
                onPressed: clearData,
                icon: const Icon(Icons.close, size: 20),
              )
          ],
        ),
      ),
    );
  }
}
