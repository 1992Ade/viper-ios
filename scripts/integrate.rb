#!/usr/bin/env ruby
# ViPER Player — wires the ViPER sources into the vlc-ios submodule.
#
# Run from the repository root, after `pod install` in vlc-ios/:
#   ruby scripts/integrate.rb
#
# Uses the xcodeproj gem that ships with CocoaPods. Idempotent: running it
# twice does not add files twice. Only touches the VLC-iOS target.

require 'fileutils'
require 'xcodeproj'

ROOT = File.expand_path('..', __dir__)
VLC = File.join(ROOT, 'vlc-ios')
PROJECT_PATH = File.join(VLC, 'VLC.xcodeproj')
TARGET_NAME = 'VLC-iOS'
DISPLAY_NAME = 'ViPER Player'
BUNDLE_ID = 'com.1992ade.viperplayer'
DEPLOYMENT_TARGET = '14.0'

# Forced includes: ViPERDSP relies on transitive standard headers.
DSP_CXX_FLAGS = '-std=c++17 -O3 -include cstdint -include cstring -include cstddef -include cmath -include cstdlib'
DSP_C_FLAGS = '-O3'

project = Xcodeproj::Project.open(PROJECT_PATH)
target = project.targets.find { |t| t.name == TARGET_NAME } or abort("target #{TARGET_NAME} not found")

viper_group = project.main_group['ViPER'] || project.main_group.new_group('ViPER')

def group_for(parent, rel_dir)
  rel_dir.split('/').reject(&:empty?).reduce(parent) { |g, name| g[name] || g.new_group(name) }
end

def add_source(project, target, group, abs_path, flags = nil)
  ref = group.files.find { |f| f.real_path.to_s == abs_path } || group.new_reference(abs_path)
  ref.source_tree = '<absolute>' if ref.source_tree != '<absolute>'
  unless abs_path.end_with?('.h')
    build_file = target.source_build_phase.files.find { |bf| bf.file_ref == ref } ||
                 target.source_build_phase.add_file_reference(ref)
    build_file.settings = { 'COMPILER_FLAGS' => flags } if flags
  end
  ref
end

# --- Native engine: its own static library so VLC's ObjC prefix header and
#     precompiled headers never apply to the plain C / C++ sources.
engine = project.targets.find { |t| t.name == 'ViperEngine' } ||
         project.new_target(:static_library, 'ViperEngine', :ios, DEPLOYMENT_TARGET)
engine.build_configurations.each do |config|
  s = config.build_settings
  s['HEADER_SEARCH_PATHS'] = ['$(inherited)', "#{ROOT}/Engine", "#{ROOT}/ViPERDSP", "#{ROOT}/ViPERDSP/include"]
  s['IPHONEOS_DEPLOYMENT_TARGET'] = DEPLOYMENT_TARGET
  s['CLANG_CXX_LANGUAGE_STANDARD'] = 'c++17'
  s['CLANG_CXX_LIBRARY'] = 'libc++'
  s['CLANG_ENABLE_OBJC_ARC'] = 'YES'
  s['GCC_PRECOMPILE_PREFIX_HEADER'] = 'NO'
  s['GCC_PREFIX_HEADER'] = ''
  s['SKIP_INSTALL'] = 'YES'
  s['SDKROOT'] = 'iphoneos'
  s['SUPPORTED_PLATFORMS'] = 'iphoneos iphonesimulator'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['GCC_OPTIMIZATION_LEVEL'] = '3' if config.name != 'Debug'
  s['CODE_SIGNING_ALLOWED'] = 'NO'
end

engine_group = group_for(viper_group, 'Engine')
Dir[File.join(ROOT, 'Engine', '*.{h,c,m,cpp}')].sort.each do |path|
  flags = path.end_with?('.cpp') ? DSP_CXX_FLAGS : nil
  add_source(project, engine, engine_group, path, flags)
end

# --- ViPERDSP: same source list as its CMakeLists.txt
cmake = File.read(File.join(ROOT, 'ViPERDSP', 'CMakeLists.txt'))
list = cmake[/set\(VIPERDSP_SOURCES(.*?)\)/m, 1] or abort('VIPERDSP_SOURCES not found')
dsp_group = group_for(viper_group, 'ViPERDSP')
list.lines.map { |l| l.sub(/#.*/, '').strip }.reject(&:empty?)
    .flat_map(&:split).select { |t| t.end_with?('.c', '.cpp') }.each do |rel|
  path = File.join(ROOT, 'ViPERDSP', rel)
  abort("missing DSP source #{path}") unless File.exist?(path)
  add_source(project, engine, dsp_group, path, rel.end_with?('.c') ? DSP_C_FLAGS : DSP_CXX_FLAGS)
end

target.add_dependency(engine) unless target.dependencies.any? { |d| d.target == engine }
engine.build_configurations.each { |c| c.build_settings['PRODUCT_NAME'] = 'ViperEngine' }
# Linked with -lViperEngine below: the product file reference created by
# xcodeproj ends up as an empty "-l" in Xcode 16's link line.
target.frameworks_build_phase.files.select { |f| f.file_ref == engine.product_reference }.each(&:remove_from_project)

# --- Swift app (ported ViPER4Android UI + logic)
Dir[File.join(ROOT, 'App', '**', '*.swift')].sort.each do |path|
  rel_dir = File.dirname(path).sub(File.join(ROOT, 'App'), '')
  add_source(project, target, group_for(viper_group, "App/#{rel_dir}"), path)
end

# --- Localized Viper.strings (variant group)
variant = viper_group.children.find { |c| c.isa == 'PBXVariantGroup' && c.name == 'Viper.strings' }
unless variant
  variant = project.new(Xcodeproj::Project::Object::PBXVariantGroup)
  variant.name = 'Viper.strings'
  viper_group << variant
  Dir[File.join(ROOT, 'Resources', 'Localization', '*.lproj', 'Viper.strings')].sort.each do |path|
    ref = variant.new_reference(path)
    ref.source_tree = '<absolute>'
    ref.name = File.basename(File.dirname(path), '.lproj')
    ref.last_known_file_type = 'text.plist.strings'
  end
  target.resources_build_phase.add_file_reference(variant)
end
variant.children.each do |ref|
  lang = File.basename(File.dirname(ref.real_path.to_s), '.lproj')
  project.root_object.known_regions |= [lang]
end

# --- Jailbreak tweak packages shipped inside the app (copied by CI into
#     Resources/Tweak; the app hands them to Sileo/Zebra/Filza).
# Stored as opaque ".payload" files: Xcode treats a .deb (an ar archive) as a
# static library and strips it while copying, rewriting it in BSD ar format,
# which dpkg cannot read ("bad deb" in Sileo).
Dir[File.join(ROOT, 'Resources', 'Tweak', '*.payload')].sort.each do |path|
  next if viper_group.files.any? { |f| f.real_path.to_s == path }
  ref = viper_group.new_reference(path)
  ref.source_tree = '<absolute>'
  ref.last_known_file_type = 'file'
  target.resources_build_phase.add_file_reference(ref)
end

# --- Build settings
target.build_configurations.each do |config|
  s = config.build_settings
  s['HEADER_SEARCH_PATHS'] = Array(s['HEADER_SEARCH_PATHS'] || '$(inherited)') |
                             ["#{ROOT}/Engine", "#{ROOT}/ViPERDSP", "#{ROOT}/ViPERDSP/include"]
  s['IPHONEOS_DEPLOYMENT_TARGET'] = DEPLOYMENT_TARGET
  s['PRODUCT_BUNDLE_IDENTIFIER'] = BUNDLE_ID
  s['CODE_SIGN_ENTITLEMENTS'] = ''
  s['DEVELOPMENT_TEAM'] = ''
  s['CLANG_CXX_LANGUAGE_STANDARD'] = 'c++17'
  s['CLANG_CXX_LIBRARY'] = 'libc++'
  # Xcode 16 + CocoaPods modular headers: the precompiled bridging header
  # trips over duplicate module maps (AppAuth). Parse it per compile instead.
  s['SWIFT_PRECOMPILE_BRIDGING_HEADER'] = 'NO'
  # Classic binds keep the AudioUnitSetProperty rebinding (fishhook) reliable.
  ['OTHER_LDFLAGS', 'OTHER_LDFLAGS[sdk=iphoneos*]'].each do |key|
    flags = Array(s[key] || '$(inherited)')
    s[key] = flags | ['-Wl,-no_fixup_chains', '-lc++', '-ObjC', '-lViperEngine']
  end
end
project.save

# --- Bridging header: expose the C bridge and the tap to Swift
bridging = File.join(VLC, 'Sources', 'Headers', 'VLC-iOS-Bridging-Header.h')
text = File.read(bridging)
unless text.include?('ViperBridge.h')
  File.write(bridging, text + "\n// ViPER Player\n#import \"ViperBridge.h\"\n#import \"ViperAudioTap.h\"\n#import \"ViperSystemLink.h\"\n")
end

# --- Prefix header: VLC's PCH imports ObjC frameworks unguarded, which breaks
#     the plain C / C++ files (ViPERDSP, bridge, fishhook). Guard it.
pch = File.join(VLC, 'Sources', 'Headers', 'VLC-iOS-Prefix-Header.pch')
text = File.read(pch)
unless text.include?('ViPER Player guard')
  text = text.sub("#import <Availability.h>\n", "#import <Availability.h>\n\n#ifdef __OBJC__ // ViPER Player guard\n")
  File.write(pch, text + "\n#endif // ViPER Player guard\n")
end

# --- ViPER tab, right after Audio
coordinator = File.join(VLC, 'Sources', 'App', 'iOS', 'TabBarCoordinator.swift')
text = File.read(coordinator)
# Three tabs only: Video, Audio, ViPER. Playlists, Browse and Settings open
# from the top bar of Video and Audio (ViperLibraryNav).
unless text.include?('ViperTabViewController()')
  tabs = /PlaylistViewController\(mediaLibraryService: mediaLibraryService\),\s*VLCServerListViewController\(medialibraryService: mediaLibraryService\),\s*SettingsController\(mediaLibraryService: mediaLibraryService\)/
  abort('tab list not found') unless text =~ tabs
  text = text.sub(tabs, 'ViperTabViewController()')
  # The ViPER tab draws its own bar: no navigation controller around it (a
  # hidden one still shifted the page down on first launch).
  wrap = 'tabBarController.viewControllers = controllers.map { UINavigationController(rootViewController: $0) }'
  abort('tab wrap not found') unless text.include?(wrap)
  text = text.sub(wrap, 'tabBarController.viewControllers = controllers.map { $0 is ViperTabViewController ? $0 : UINavigationController(rootViewController: $0) }')
  index = 'tabBarController.selectedIndex = UserDefaults.standard.integer(forKey: kVLCTabBarIndex)'
  abort('tab index not found') unless text.include?(index)
  text = text.sub(index, 'tabBarController.selectedIndex = min(max(UserDefaults.standard.integer(forKey: kVLCTabBarIndex), 0), controllers.count - 1)')
  # Home-screen shortcuts for the removed tabs: open them from Audio / Video.
  { 'PlaylistViewController' => ['?? 2', 1, '.playlists'],
    'VLCServerListViewController' => ['?? 3', 0, '.browse'] }.each do |klass, (fallback, tab, dest)|
    old = /tabBarController\.selectedIndex = tabBarController\.viewControllers\?\.firstIndex\(where: \{ vc -> Bool in\s*vc is #{klass}\s*\}\) #{Regexp.escape(fallback)}/
    abort("shortcut #{klass} not found") unless text =~ old
    text = text.sub(old, "tabBarController.selectedIndex = #{tab}\n" \
      "            if let nav = tabBarController.selectedViewController as? UINavigationController {\n" \
      "                nav.popToRootViewController(animated: false)\n" \
      "                ViperLibraryNav.open(#{dest}, service: mediaLibraryService, in: nav)\n" \
      '            }')
  end
  File.write(coordinator, text)
end

# Video/Audio top bar: Playlists + Browse on the left, Settings on the right.
media_vc = File.join(VLC, 'Sources', 'Media Library', 'MediaViewControllers', 'MediaViewController.swift')
text = File.read(media_vc)
unless text.include?('ViperLibraryNav')
  anchor = 'mediaCategoryViewController.navigationItem.rightBarButtonItems = showButtons ? rightBarButtons : nil'
  abort('media bar anchor not found') unless text.include?(anchor)
  File.write(media_vc, text.sub(anchor, <<~SWIFT.chomp))
    #{anchor}
            if mediaCategoryViewController === self, !isEditing,
               self is VideoViewController || self is AudioViewController {
                navigationItem.leftBarButtonItems = ViperLibraryNav.leftItems(for: self)
                navigationItem.rightBarButtonItems = [ViperLibraryNav.settingsItem(for: self)] + ((showButtons ? rightBarButtons : nil) ?? [])
            }
  SWIFT
end

# About: our own page (ViPER Player, based on VLC, credits, licences).
settings_vc = File.join(VLC, 'Sources', 'Settings', 'Controller', 'SettingsController.swift')
text = File.read(settings_vc)
about = /let aboutController = AboutController\(\)\s*let aboutNavigationController = [^\n]*\n\s*present\(aboutNavigationController, animated: true\)/
if text =~ about
  File.write(settings_vc, text.sub(about, 'ViperAboutController.present(from: self)'))
elsif !text.include?('ViperAboutController')
  abort('about anchor not found')
end

# --- App name
plist = File.join(VLC, 'Resources', 'iOS', 'Info.plist')
system('/usr/libexec/PlistBuddy', '-c', "Set :CFBundleDisplayName #{DISPLAY_NAME}", plist) or abort('PlistBuddy failed')
system('/usr/libexec/PlistBuddy', '-c', "Set :CFBundleName #{DISPLAY_NAME}", plist) or abort('PlistBuddy failed')
version = File.read(File.join(ROOT, 'VERSION')).strip
system('/usr/libexec/PlistBuddy', '-c', "Set :CFBundleShortVersionString #{version}", plist) or abort('PlistBuddy failed')
# VLC version shown in About ("Based on VLC for iOS 3.7.4"), expanded at build.
system('/usr/libexec/PlistBuddy', '-c', 'Delete :VLCBaseVersion', plist, err: File::NULL)
system('/usr/libexec/PlistBuddy', '-c', 'Add :VLCBaseVersion string $(MARKETING_VERSION)', plist) or abort('PlistBuddy failed')

# --- Icons: app icon + tab bar image
assets = File.join(VLC, 'Resources', 'iOS', 'Images.xcassets')
FileUtils.rm_rf(File.join(assets, 'AppIcon.appiconset'))
FileUtils.cp_r(File.join(ROOT, 'Resources', 'Icon', 'AppIcon.appiconset'), assets)
FileUtils.rm_rf(File.join(assets, 'ViperTab.imageset'))
FileUtils.cp_r(File.join(ROOT, 'Resources', 'Icon', 'ViperTab.imageset'), assets)

# --- Branding: no VLC cone or orange (VLC is a VideoLAN trademark)
brand = File.join(ROOT, 'Resources', 'Branding')
{
  File.join(assets, 'vlc-xmas.imageset') => %w[vlc-xmas.png vlc-xmas@2x.png vlc-xmas@3x.png],
  File.join(assets, 'LaunchScreen', 'LaunchCone.imageset') => %w[LaunchCone.png LaunchCone@2x.png LaunchCone@3x.png],
  File.join(assets, 'NetworkController', 'vlc-sharing.imageset') => %w[menuCone.png menuCone@2x.png menuCone@3x.png],
  File.join(VLC, 'Resources', 'iOS') => %w[VLCCone512x512.png],
}.each do |dir, files|
  files.each do |f|
    abort("missing #{dir}/#{f}") unless File.exist?(File.join(dir, f))
    FileUtils.cp(File.join(brand, f), File.join(dir, f))
  end
end

# Orange PNG icons (Wi-Fi sharing, network, edit and player menus…)
# recoloured to ViPER violet (Resources/Branding/Recolored mirrors the asset
# catalog layout).
recolored = File.join(ROOT, 'Resources', 'Branding', 'Recolored')
Dir[File.join(recolored, '**', '*.png')].each do |src|
  dst = File.join(assets, src.delete_prefix(recolored + '/'))
  abort("missing #{dst}") unless File.exist?(dst)
  FileUtils.cp(src, dst)
end

# Launch screen background: ViPER icon background instead of VLC orange.
launch = File.join(VLC, 'Resources', 'iOS', 'Launch Screen.storyboard')
text = File.read(launch)
orange_bg = 'red="1" green="0.51764705879999995" blue="0.0" alpha="1" colorSpace="calibratedRGB"'
if text.include?(orange_bg)
  File.write(launch, text.sub(orange_bg, 'red="0.1176" green="0.1059" blue="0.2941" alpha="1" colorSpace="calibratedRGB"'))
end

# Accent colour: ViPER violet (light theme = ViPER primary #6100ED; dark
# themes use a lighter violet that keeps white button text readable).
theme = File.join(VLC, 'Sources', 'UI Elements', 'PresentationTheme.swift')
text = File.read(theme)
if text.include?('UIColor(0xFF8800)')
  light, rest = text.split('orangeUI: UIColor(0xFF8800)', 2)
  text = light + 'orangeUI: UIColor(0x6100ED)' + rest.gsub('orangeUI: UIColor(0xFF8800)', 'orangeUI: UIColor(0x8A5CFF)')
  text = text.sub('orangeDarkAccent: UIColor(0xFF8800)', 'orangeDarkAccent: UIColor(0x4F00C9)')
             .gsub('orangeDarkAccent: UIColor(0xD57200)', 'orangeDarkAccent: UIColor(0x6100ED)')
  File.write(theme, text)
end
# Top bars and pages like the ViPER tab: bar = ViPER primaryContainer with
# onPrimaryContainer title/icons, page = ViPER surface (Material 3 palette of
# App/UI/Components/Theme.swift). The black theme keeps its black page.
text = File.read(theme)
unless text.include?('navigationbarColor: UIColor(0xE8DDFF)')
  palettes = {
    'brightPalette' => { 'navigationbarColor' => '0xE8DDFF', 'navigationbarTextColor' => '0x21005E',
                         'background' => '0xFFFBFE', 'cellBackgroundA' => '0xFFFBFE', 'cellBackgroundB' => '0xECE6F0',
                         'separatorColor' => '0xE7E0EC', 'mediaCategorySeparatorColor' => '0xE7E0EC',
                         'tabBarColor' => '0xF3EDF7' },
    'darkPalette' => { 'navigationbarColor' => '0x4F00C9', 'navigationbarTextColor' => '0xE8DDFF',
                       'background' => '0x1C1B1F', 'cellBackgroundA' => '0x1C1B1F', 'cellBackgroundB' => '0x36343B',
                       'separatorColor' => '0x2B2930', 'mediaCategorySeparatorColor' => '0x2B2930',
                       'tabBarColor' => '0x211F26' },
    'blackPalette' => { 'navigationbarColor' => '0x4F00C9', 'navigationbarTextColor' => '0xE8DDFF' }
  }
  palettes.each do |name, fields|
    start = text.index("let #{name} = ColorPalette(") or abort("#{name} not found")
    stop = text.index("\n\n", start)
    block = text[start...stop]
    fields.each do |field, hex|
      re = /#{field}: UIColor\(0x[0-9A-F]{6}\)/
      abort("#{name}.#{field} not found") unless block =~ re
      block = block.sub(re, "#{field}: UIColor(#{hex})")
    end
    text = text[0...start] + block + text[stop..]
  end
  File.write(theme, text)
end
# Bar buttons take the title colour (ViPER bar icons), no hairline under the
# bar, title weight like the ViPER bar.
appearance = File.join(VLC, 'Sources', 'Helpers', 'AppearanceManager.swift')
text = File.read(appearance)
unless text.include?('shadowColor = .clear')
  tint = 'UINavigationBar.appearance().tintColor = theme.colors.orangeUI'
  abort('nav tint not found') unless text.include?(tint)
  text = text.sub(tint, 'UINavigationBar.appearance().tintColor = theme.colors.navigationbarTextColor')
  bar = 'navBarAppearance.backgroundColor = PresentationTheme.current.colors.navigationbarColor'
  abort('nav appearance not found') unless text.include?(bar)
  text = text.sub(bar, "#{bar}\n        navBarAppearance.shadowColor = .clear")
  text = text.sub('navBarAppearance.titleTextAttributes = [.foregroundColor: PresentationTheme.current.colors.navigationbarTextColor]',
                  'navBarAppearance.titleTextAttributes = [.foregroundColor: PresentationTheme.current.colors.navigationbarTextColor, .font: UIFont.systemFont(ofSize: 22)]')
  File.write(appearance, text)
end
text = File.read(coordinator)
nav_tint = 'navController.navigationBar.tintColor = colors.orangeUI'
abort('coordinator nav tint not found') unless text.include?(nav_tint) || text.include?('navigationBar.tintColor = colors.navigationbarTextColor')
File.write(coordinator, text.sub(nav_tint, 'navController.navigationBar.tintColor = colors.navigationbarTextColor'))

# Hard-coded orange: onboarding text colour (ObjC), and every orange colour
# in the interface files ("Learn more" button, mini player progress bar,
# migration screen, selection overlays…).
presets = File.join(VLC, 'Sources', 'Extensions', 'UIKit', 'UIColor+Presets.m')
text = File.read(presets)
File.write(presets, text.gsub('colorWithRed:1.0f green:(132.0f/255.0f) blue:0.0f',
                              'colorWithRed:(138.0f/255.0f) green:(92.0f/255.0f) blue:1.0f'))
orange = /red="(?:1|0\.9\d*)" green="0\.[4-6]\d*" blue="0(?:\.[01]\d*)?"/
Dir[File.join(VLC, 'Sources', '**', '*.{xib,storyboard}')].each do |path|
  text = File.read(path, encoding: 'UTF-8')
  next unless text =~ orange
  File.write(path, text.gsub(orange, 'red="0.5412" green="0.3608" blue="1"'))
end

# "Learn more" and the first-launch guide end on a VLC donation page:
# show ViPER Player's "where to put your files" help instead.
empty = File.join(VLC, 'Sources', 'Media Library', 'VLCEmptyLibraryView.m')
text = File.read(empty)
learn = /- \(IBAction\)learnMore:\(id\)sender\n\{.*?\n\}/m
abort('learnMore not found') unless text =~ learn
File.write(empty, text.sub(learn, "- (IBAction)learnMore:(id)sender\n{\n    [ViperFilesHelp presentFrom:self.window.rootViewController];\n}"))

category = File.join(VLC, 'Sources', 'Media Library', 'MediaCategories', 'MediaCategoryViewController.swift')
text = File.read(category)
guide = /let firstStepController = VLCFirstStepsViewController\(\)\n.*?self\.present\(navigationController, animated: true\)\n/m
abort('first-launch guide not found') unless text =~ guide
File.write(category, text.sub(guide, "ViperFilesHelp.present(from: self)\n"))

# No VLC donation requests: monthly nag screen and the Settings row.
nag = /\} else \{\n\s*if userDefaults\.bool\(forKey: kVLCHasActiveSubscription\).*?self\.present\(donationNC, animated: true\)\n\s*\}\n(\s*)\}/m
text = File.read(category)
abort('donation nag not found') unless text =~ nag
File.write(category, text.sub(nag) { "}" })
settings = File.join(VLC, 'Sources', 'Settings', 'Controller', 'SettingsController.swift')
text = File.read(settings)
donate_rows = "case .donation:\n            return DonationOptions.allCases.count"
abort('settings donation section not found') unless text.include?(donate_rows)
File.write(settings, text.sub(donate_rows, "case .donation:\n            return 0"))

violet = 'PresentationTheme.current.colors.orangeUI'
{
  'Sources/Network/Favorite/FavoriteHeaderContentView.swift' => [['UIColor.orange', violet]],
  'Sources/Media Library/Editing/EditToolbar.swift' => [['tintColor = .orange', "tintColor = #{violet}"]],
  'Sources/UI Elements/ActionSheet/ActionSheetCell.swift' => [['onTintColor = .orange', "onTintColor = #{violet}"]],
  'Sources/Media Library/Editing/EditButtons.swift' => [['tintColor = .orange', "tintColor = #{violet}"]],
  'Sources/Media Library/MediaCategoryCells/MediaGridCollectionCell.swift' => [['UIColor.orange.', "#{violet}."]],
  'Sources/Playback/Player/VideoPlayer-iOS/Subviews/MediaNavigationBar.swift' => [['activeTintColor = .orange', "activeTintColor = #{violet}"]],
}.each do |rel, subs|
  path = File.join(VLC, rel)
  text = File.read(path)
  subs.each { |from, to| text = text.gsub(from, to) }
  File.write(path, text)
end

puts 'ViPER integrated into VLC-iOS'
