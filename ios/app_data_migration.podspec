#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint app_data_migration.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'app_data_migration'
  s.version          = '0.0.1-dev.2'
  s.summary          = 'Flutter integration for system app data transfer.'
  s.description      = 'Stages Android exports and exposes payloads received by the iOS migration extension.'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.source           = { :path => '.' }
  s.source_files     = 'app_data_migration/Sources/app_data_migration/**/*.swift'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
