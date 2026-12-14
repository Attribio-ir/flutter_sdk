Pod::Spec.new do |s|
  s.name                  = 'test_lib'
  s.version               = '5.8.0'
  s.summary               = 'Attribio test library for iOS platform'
  s.description           = <<-DESC
                            Attribio test library for iOS platform.
                            DESC
  s.homepage              = 'https://attribio.ir'
  s.license               = { :file => '../LICENSE' }
  s.author                = 'Attribio'
  s.source                = { :path => '.' }
  s.source_files          = 'Classes/**/*'
  s.public_header_files   = 'Classes/**/*.h'
  s.preserve_paths        = 'AttribioTestLibrary.framework'
  s.xcconfig              = { 'OTHER_LDFLAGS' => '-framework AttribioTestLibrary' }
  s.vendored_frameworks   = 'AttribioTestLibrary.framework'
  s.ios.deployment_target = '8.0'

  s.dependency 'Flutter'
end
