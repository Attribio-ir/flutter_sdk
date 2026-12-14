Pod::Spec.new do |s|
  s.name                  = 'attribio_sdk'
  s.version               = '5.8.0'
  s.summary               = 'Attribio Flutter SDK for iOS platform'
  s.description           = <<-DESC
                            Attribio Flutter SDK for iOS platform.
                            DESC
  s.homepage              = 'https://attribio.ir'
  s.license               = { :file => '../LICENSE' }
  s.author                = 'Attribio'
  s.source                = { :path => '.' }
  s.source_files          = 'attribio_sdk/Sources/attribio_sdk/**/*'
  s.public_header_files   = 'attribio_sdk/Sources/attribio_sdk/include/**/*.h'
  s.ios.deployment_target = '12.0'

  s.dependency 'Flutter'
  s.dependency 'Attribio', '5.8.0'
end
