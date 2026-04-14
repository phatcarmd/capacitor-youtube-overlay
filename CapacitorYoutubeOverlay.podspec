Pod::Spec.new do |s|
  s.name = 'CapacitorYoutubeOverlay'
  s.version = '1.0.0'
  s.summary = 'Capacitor plugin: native WKWebView YouTube overlay for iOS (fixes Error 153)'
  s.license = 'MIT'
  s.homepage = 'https://github.com/yourorg/capacitor-youtube-overlay'
  s.author = 'Your Organization'
  s.source = { :git => 'https://github.com/yourorg/capacitor-youtube-overlay.git', :tag => s.version.to_s }
  s.source_files = 'ios/Plugin/**/*.{swift,h,m,c,cc,mm,cpp}'
  s.ios.deployment_target = '14.0'
  s.dependency 'Capacitor'
  s.swift_version = '5.5'
end
