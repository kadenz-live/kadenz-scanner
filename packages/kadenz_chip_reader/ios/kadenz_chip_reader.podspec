Pod::Spec.new do |s|
  s.name             = 'kadenz_chip_reader'
  s.version          = '1.0.0'
  s.summary          = 'Reads the number of NTAG21x and MIFARE Ultralight chips.'
  s.homepage         = 'https://kadenz.live'
  s.license          = { :type => 'MIT' }
  s.author           = 'Kadenz'
  s.source           = { :path => '.' }
  s.source_files     = 'kadenz_chip_reader/Sources/kadenz_chip_reader/**/*'
  s.dependency 'Flutter'
  s.platform         = :ios, '15.0'
  s.swift_version    = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
end
