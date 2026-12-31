Pod::Spec.new do |s|
  s.name         = 'PentabitAnalytics'
  s.version      = '0.3.0.1'
  s.summary      = 'Pentabit Analytics SDK for iOS'
  s.homepage     = 'https://www.pentabitlabs.com/'
  s.license      = { :type => 'Proprietary' }
  s.author       = 'Pentabit Labs'
  s.source       = { :http => 'https://pentabit-labs-llc.github.io/pentabitads/ios/analytics-0.3.0.1/PentabitAnalytics-iOS.zip' }
  s.vendored_frameworks = 'PentabitAnalytics.xcframework'
  s.libraries    = 'sqlite3'
  s.ios.deployment_target = '14.0'
end
