import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:uuid/uuid.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class LocationSearchField extends StatefulWidget {
  final Function(String)? onPlaceSelected;
  final String hintText;
  final bool showClearButton;
  final EdgeInsetsGeometry? padding;

  const LocationSearchField({
    super.key,
    this.onPlaceSelected,
    this.hintText = "Search for a location...",
    this.showClearButton = true,
    this.padding,
  });

  @override
  _LocationSearchFieldState createState() => _LocationSearchFieldState();
}

class _LocationSearchFieldState extends State<LocationSearchField> {
  final TextEditingController _controller = TextEditingController();
  final Uuid uuid = const Uuid();
  String? _sessionToken;
  List<dynamic> _placeList = [];
  bool _isLoading = false;
  String? _lastError;
  Timer? _debounceTimer;
  OverlayEntry? _overlayEntry;
  final LayerLink _layerLink = LayerLink();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _sessionToken = uuid.v4();
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (!_focusNode.hasFocus) {
      _hideOverlay();
    } else if (_controller.text.isNotEmpty && _placeList.isNotEmpty) {
      _showOverlay();
    }
  }

  void _onTextChanged() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      if (_controller.text.isNotEmpty) {
        _getSuggestions(_controller.text);
      } else {
        _hideOverlay();
        setState(() {
          _placeList = [];
          _lastError = null;
        });
      }
    });
  }

  Future<void> _getSuggestions(String input) async {
    if (input.length < 2) {
      _hideOverlay();
      setState(() => _placeList = []);
      return;
    }

    setState(() {
      _isLoading = true;
      _lastError = null;
    });

    try {
      String apiKey = dotenv.get('GOOGLE_MAPS_API_KEY');
      String baseURL = 'https://maps.googleapis.com/maps/api/place/autocomplete/json';
      String request = '$baseURL?input=${Uri.encodeComponent(input)}&key=$apiKey&sessiontoken=$_sessionToken&language=en';

      var response = await http.get(Uri.parse(request));

      if (response.statusCode == 200) {
        var data = json.decode(response.body) as Map<String, dynamic>;

        if (data['status'] == 'OK') {
          setState(() {
            _placeList = data['predictions'] as List<dynamic>;
            _lastError = null;
          });
          if (_placeList.isNotEmpty && _focusNode.hasFocus) {
            _showOverlay();
          } else {
            _hideOverlay();
          }
        } else if (data['status'] == 'ZERO_RESULTS') {
          setState(() {
            _placeList = [];
            _lastError = 'No results found';
          });
          _hideOverlay();
        } else if (data['status'] == 'REQUEST_DENIED') {
          throw Exception('API key invalid. Check your Google Cloud Console settings');
        } else {
          throw Exception('API Error: ${data['status']}');
        }
      } else {
        throw Exception('HTTP Error: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _placeList = [];
        _lastError = e.toString();
      });
      _hideOverlay();
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showOverlay() {
    _hideOverlay();

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: MediaQuery.of(context).size.width - 32,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 48),
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.4,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: _buildResultsList(),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _hideOverlay() {
    if (_overlayEntry != null) {
      _overlayEntry!.remove();
      _overlayEntry = null;
    }
  }

  void _selectPlace(dynamic place) {
    _controller.text = place['description'] as String;
    _hideOverlay();
    _focusNode.unfocus();

    if (widget.onPlaceSelected != null) {
      widget.onPlaceSelected!(place['description'] as String);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Selected: ${place['description']}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _clearSearch() {
    _controller.clear();
    _hideOverlay();
    setState(() {
      _placeList = [];
      _lastError = null;
    });
  }

  Widget _buildResultsList() {
    if (_isLoading) {
      return Container(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text('Searching...'),
          ],
        ),
      );
    }

    if (_lastError != null) {
      return Container(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _lastError!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      );
    }

    if (_placeList.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 48,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 8),
            Text(
              'No results found',
              style: TextStyle(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      itemCount: _placeList.length,
      itemBuilder: (context, index) {
        var place = _placeList[index] as Map<String, dynamic>;
        return ListTile(
          leading: const Icon(Icons.place, color: Colors.blue),
          title: Text(
            place['description'] as String,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          subtitle: place['structured_formatting']?['secondary_text'] != null
              ? Text(
            place['structured_formatting']['secondary_text'] as String,
            style: const TextStyle(fontSize: 12),
          )
              : null,
          onTap: () => _selectPlace(place),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _debounceTimer?.cancel();
    _focusNode.dispose();
    _hideOverlay();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Row(
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 12.0),
                  child: Icon(Icons.search, color: Colors.blue),
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    decoration: InputDecoration(
                      hintText: widget.hintText,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 12,
                      ),
                    ),
                  ),
                ),
                if (widget.showClearButton && _controller.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: _clearSearch,
                    color: Colors.grey,
                  ),
              ],
            ),
          ),
          if (_isLoading && !_focusNode.hasFocus)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                children: const [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 10),
                  Text('Searching...', style: TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          if (_lastError != null && !_focusNode.hasFocus)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red[100]!),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _lastError!,
                      style: TextStyle(color: Colors.red[700]),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}