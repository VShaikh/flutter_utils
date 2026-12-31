import 'dart:js_interop';

@JS('setAppFavicon')
external void _setAppFavicon(JSString href);

void setWebFavicon(String href) {
  _setAppFavicon(href.toJS);
}
