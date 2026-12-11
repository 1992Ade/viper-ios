#!/usr/bin/env ruby
# ViPER4iOS — generates Standalone/ViPER4iOS.xcodeproj: the ViPER interface
# (App/, minus the VLC tab) as its own app that drives the jailbreak tweak.
#
#   ruby scripts/make_standalone.rb
#   xcodebuild -project Standalone/ViPER4iOS.xcodeproj -scheme ViPER4iOS ...
#
# Needs the xcodeproj gem (ships with CocoaPods).

require 'fileutils'
require 'xcodeproj'

ROOT = File.expand_path('..', __dir__)
DIR = File.join(ROOT, 'Standalone')
PROJECT_PATH = File.join(DIR, 'ViPER4iOS.xcodeproj')
BUNDLE_ID = 'com.1992ade.viper4ios'
DEPLOYMENT_TARGET = '15.0' # rootless / roothide jailbreaks
VERSION = File.read(File.join(ROOT, 'VERSION')).strip

DSP_CXX_FLAGS = '-std=c++17 -O3 -include cstdint -include cstring -include cstddef -include cmath -include cstdlib'
DSP_C_FLAGS = '-O3'

FileUtils.rm_rf(PROJECT_PATH)
icon_dst = File.join(DIR, 'Assets.xcassets', 'AppIcon.appiconset')
FileUtils.rm_rf(icon_dst)
FileUtils.cp_r(File.join(ROOT, 'Resources', 'Icon', 'AppIcon.appiconset'), icon_dst)

project = Xcodeproj::Project.new(PROJECT_PATH)

def ref_for(group, path)
  ref = group.new_reference(path)
  ref.source_tree = '<absolute>'
  ref
end

# --- Engine (ViPERDSP + C bridge + link helpers), as in integrate.rb
engine = project.new_target(:static_library, 'ViperEngine', :ios, DEPLOYMENT_TARGET)
engine.build_configurations.each do |c|
  s = c.build_settings
  s['HEADER_SEARCH_PATHS'] = ['$(inherited)', "#{ROOT}/Engine", "#{ROOT}/ViPERDSP", "#{ROOT}/ViPERDSP/include", "#{ROOT}/Shared"]
  s['CLANG_CXX_LANGUAGE_STANDARD'] = 'c++17'
  s['CLANG_CXX_LIBRARY'] = 'libc++'
  s['GCC_OPTIMIZATION_LEVEL'] = '3' if c.name != 'Debug'
  s['SKIP_INSTALL'] = 'YES'
  s['CODE_SIGNING_ALLOWED'] = 'NO'
  s['PRODUCT_NAME'] = 'ViperEngine'
end
engine_group = project.main_group.new_group('Engine')
%w[ViperBridge.cpp ViperSystemLink.c].each do |f|
  bf = engine.source_build_phase.add_file_reference(ref_for(engine_group, File.join(ROOT, 'Engine', f)))
  bf.settings = { 'COMPILER_FLAGS' => DSP_CXX_FLAGS } if f.end_with?('.cpp')
end
cmake = File.read(File.join(ROOT, 'ViPERDSP', 'CMakeLists.txt'))
list = cmake[/set\(VIPERDSP_SOURCES(.*?)\)/m, 1] or abort('VIPERDSP_SOURCES not found')
dsp_group = project.main_group.new_group('ViPERDSP')
list.lines.map { |l| l.sub(/#.*/, '').strip }.reject(&:empty?)
    .flat_map(&:split).select { |t| t.end_with?('.c', '.cpp') }.each do |rel|
  path = File.join(ROOT, 'ViPERDSP', rel)
  abort("missing DSP source #{path}") unless File.exist?(path)
  bf = engine.source_build_phase.add_file_reference(ref_for(dsp_group, path))
  bf.settings = { 'COMPILER_FLAGS' => rel.end_with?('.c') ? DSP_C_FLAGS : DSP_CXX_FLAGS }
end

# --- App
app = project.new_target(:application, 'ViPER4iOS', :ios, DEPLOYMENT_TARGET)
app.add_dependency(engine)
app.frameworks_build_phase.files.each(&:remove_from_project)
swift_group = project.main_group.new_group('App')
(Dir[File.join(ROOT, 'App', '**', '*.swift')] + Dir[File.join(DIR, '*.swift')]).sort.each do |path|
  next if File.basename(path) == 'ViperTab.swift' # VLC tab + boot hook
  app.source_build_phase.add_file_reference(ref_for(swift_group, path))
end
res_group = project.main_group.new_group('Resources')
app.resources_build_phase.add_file_reference(ref_for(res_group, File.join(DIR, 'Assets.xcassets')))
variant = project.new(Xcodeproj::Project::Object::PBXVariantGroup)
variant.name = 'Viper.strings'
res_group << variant
Dir[File.join(ROOT, 'Resources', 'Localization', '*.lproj', 'Viper.strings')].sort.each do |path|
  lang = File.basename(File.dirname(path), '.lproj')
  r = variant.new_reference(path)
  r.source_tree = '<absolute>'
  r.name = lang
  r.last_known_file_type = 'text.plist.strings'
  project.root_object.known_regions |= [lang]
end
app.resources_build_phase.add_file_reference(variant)

app.build_configurations.each do |c|
  s = c.build_settings
  s['PRODUCT_NAME'] = 'ViPER4iOS'
  s['PRODUCT_BUNDLE_IDENTIFIER'] = BUNDLE_ID
  s['MARKETING_VERSION'] = VERSION
  s['INFOPLIST_FILE'] = File.join(DIR, 'Info.plist')
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['SWIFT_VERSION'] = '5.0'
  s['SWIFT_OBJC_BRIDGING_HEADER'] = File.join(DIR, 'Bridging-Header.h')
  s['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] = '$(inherited) VIPER_STANDALONE'
  s['HEADER_SEARCH_PATHS'] = ['$(inherited)', "#{ROOT}/Engine", "#{ROOT}/Shared"]
  s['OTHER_LDFLAGS'] = ['$(inherited)', '-lc++', '-lViperEngine']
  s['ASSETCATALOG_COMPILER_APPICON_NAME'] = 'AppIcon'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['CODE_SIGNING_ALLOWED'] = 'NO'
  s['CODE_SIGN_IDENTITY'] = ''
  s['DEVELOPMENT_TEAM'] = ''
  s['ENABLE_BITCODE'] = 'NO'
end

project.save
scheme = Xcodeproj::XCScheme.new
scheme.configure_with_targets(app, nil)
scheme.save_as(PROJECT_PATH, 'ViPER4iOS', true)
puts "Generated #{PROJECT_PATH}"
