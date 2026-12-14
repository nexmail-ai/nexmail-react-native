require 'json'

package = JSON.parse(File.read(File.join(__dir__, 'package.json')))

Pod::Spec.new do |s|
  s.name         = 'NexmailReactNative'
  s.version      = package['version']
  s.summary      = package['description']
  s.homepage     = package['homepage']
  s.license      = package['license']
  s.author       = package['author']
  s.platforms    = { :ios => '15.1' }
  s.source       = { :git => 'https://github.com/nexmail-ai/nexmail-react-native.git', :tag => s.version.to_s }
  s.source_files = 'ios/**/*.{h,mm,swift}'
  s.private_header_files = 'ios/**/*.h'
  s.swift_version = '5.9'

  install_modules_dependencies(s)
  spm_dependency(
    s,
    url: 'https://github.com/nexmail-ai/nexmail-ios.git',
    requirement: { kind: 'upToNextMajorVersion', minimumVersion: '0.1.0' },
    products: ['NexmailPush']
  )
end
