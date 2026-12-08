"""Generate a dependency-free Xcode project. No user photographs are included."""
from pathlib import Path
from hashlib import sha1
from xml.sax.saxutils import escape
import json
import plistlib

ROOT = Path(__file__).resolve().parents[1]
objects = {}

def ident(key):
    return sha1(key.encode()).hexdigest()[:24].upper()

def obj(key, **value):
    uid = ident(key)
    objects[uid] = value
    return uid

def encode(value, indent=0):
    if isinstance(value, dict):
        return '{\n' + ''.join('\t'*(indent+1)+json.dumps(k)+' = '+encode(v, indent+1)+';\n' for k,v in value.items()) + '\t'*indent+'}'
    if isinstance(value, list):
        return '(' + ', '.join(encode(v, indent) for v in value) + ')'
    if isinstance(value, int):
        return str(value)
    return json.dumps(str(value), ensure_ascii=False)

def main():
    project = ROOT / 'Emulsion.xcodeproj'
    project.mkdir(exist_ok=True)
    target_ids = {name: ident('target:'+name) for name in ['Emulsion','EmulsionTests','EmulsionUITests']}
    groups = []
    targets = []
    products = []
    for name, directory, suffix, product_type in [
        ('Emulsion','App','app','application'),
        ('EmulsionTests','Tests','xctest','bundle.unit-test'),
        ('EmulsionUITests','UITests','xctest','bundle.ui-testing')]:
        references, source_files = [], []
        for file in sorted((ROOT / directory).glob('*.swift')):
            ref = obj('file:'+str(file.relative_to(ROOT)), isa='PBXFileReference', lastKnownFileType='sourcecode.swift', path=file.name, sourceTree='<group>')
            references.append(ref)
            source_files.append(obj('build:'+str(file.relative_to(ROOT)), isa='PBXBuildFile', fileRef=ref))
        resources = []
        if name == 'Emulsion':
            asset = obj('asset', isa='PBXFileReference', lastKnownFileType='folder.assetcatalog', path='Assets.xcassets', sourceTree='<group>')
            references.append(asset)
            resources.append(obj('assetBuild', isa='PBXBuildFile', fileRef=asset))
        groups.append(obj('group:'+directory, isa='PBXGroup', children=references, path=directory, sourceTree='<group>'))
        product = obj('product:'+name, isa='PBXFileReference', explicitFileType='wrapper.application' if suffix=='app' else 'wrapper.cfbundle', includeInIndex=0, path=name+'.'+suffix, sourceTree='BUILT_PRODUCTS_DIR')
        products.append(product)
        phases = [obj('sourcePhase:'+name, isa='PBXSourcesBuildPhase', buildActionMask=2147483647, files=source_files, runOnlyForDeploymentPostprocessing=0),
                  obj('frameworkPhase:'+name, isa='PBXFrameworksBuildPhase', buildActionMask=2147483647, files=[], runOnlyForDeploymentPostprocessing=0),
                  obj('resourcePhase:'+name, isa='PBXResourcesBuildPhase', buildActionMask=2147483647, files=resources, runOnlyForDeploymentPostprocessing=0)]
        configs = []
        for config in ['Debug','Release']:
            settings = dict(PRODUCT_NAME='$(TARGET_NAME)', PRODUCT_BUNDLE_IDENTIFIER='app.emulsion.ipad'+('' if name=='Emulsion' else '.'+name),
                            SWIFT_VERSION='5.0', IPHONEOS_DEPLOYMENT_TARGET='17.0', TARGETED_DEVICE_FAMILY='2',
                            SDKROOT='iphoneos', SUPPORTED_PLATFORMS='iphoneos iphonesimulator',
                            CODE_SIGN_STYLE='Automatic', DEVELOPMENT_TEAM='', GENERATE_INFOPLIST_FILE='YES',
                            SWIFT_OPTIMIZATION_LEVEL='-Onone' if config=='Debug' else '-O',
                            SWIFT_ACTIVE_COMPILATION_CONDITIONS='DEBUG' if config=='Debug' else '',
                            DEBUG_INFORMATION_FORMAT='dwarf' if config=='Debug' else 'dwarf-with-dsym',
                            LD_RUNPATH_SEARCH_PATHS=['$(inherited)','@executable_path/Frameworks','@loader_path/Frameworks'])
            if name == 'Emulsion':
                settings.update(GENERATE_INFOPLIST_FILE='NO', INFOPLIST_FILE='App/Info.plist',
                                ASSETCATALOG_COMPILER_APPICON_NAME='AppIcon', CURRENT_PROJECT_VERSION='1', MARKETING_VERSION='1.0.0',
                                ENABLE_TESTABILITY='YES', SUPPORTS_MACCATALYST='NO', SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD='NO')
            elif name == 'EmulsionTests':
                settings.update(TEST_HOST='$(BUILT_PRODUCTS_DIR)/Emulsion.app/Emulsion', BUNDLE_LOADER='$(TEST_HOST)')
            else:
                settings.update(TEST_TARGET_NAME='Emulsion')
            configs.append(obj('config:'+name+config, isa='XCBuildConfiguration', buildSettings=settings, name=config))
        config_list = obj('configs:'+name, isa='XCConfigurationList', buildConfigurations=configs, defaultConfigurationIsVisible=0, defaultConfigurationName='Release')
        dependencies = []
        if name != 'Emulsion':
            proxy = obj('proxy:'+name, isa='PBXContainerItemProxy', containerPortal=ident('project'), proxyType=1, remoteGlobalIDString=target_ids['Emulsion'], remoteInfo='Emulsion')
            dependencies.append(obj('dependency:'+name, isa='PBXTargetDependency', target=target_ids['Emulsion'], targetProxy=proxy))
        target = obj('target:'+name, isa='PBXNativeTarget', buildConfigurationList=config_list, buildPhases=phases,
                     buildRules=[], dependencies=dependencies, name=name, productName=name, productReference=product,
                     productType='com.apple.product-type.'+product_type)
        targets.append(target)
    products_group = obj('products', isa='PBXGroup', children=products, name='Products', sourceTree='<group>')
    root_group = obj('mainGroup', isa='PBXGroup', children=groups+[products_group], sourceTree='<group>')
    configs = [obj('projectConfig:'+name, isa='XCBuildConfiguration', buildSettings=dict(CLANG_ENABLE_MODULES='YES', CLANG_ENABLE_OBJC_ARC='YES', SWIFT_STRICT_CONCURRENCY='targeted'), name=name) for name in ['Debug','Release']]
    config_list = obj('projectConfigs', isa='XCConfigurationList', buildConfigurations=configs, defaultConfigurationIsVisible=0, defaultConfigurationName='Release')
    root = obj('project', isa='PBXProject', attributes={'LastUpgradeCheck':'1600','BuildIndependentTargetsInParallel':'YES'}, buildConfigurationList=config_list, compatibilityVersion='Xcode 14.0', developmentRegion='zh-Hans', hasScannedForEncodings=0, knownRegions=['zh-Hans','en','Base'], mainGroup=root_group, productRefGroup=products_group, projectDirPath='', projectRoot='', targets=targets)
    (project/'project.pbxproj').write_text('// !$*UTF8*$!\n'+encode(dict(archiveVersion=1, classes={}, objectVersion=56, objects=objects, rootObject=root))+'\n', encoding='utf-8')
    scheme_dir = project/'xcshareddata/xcschemes'
    scheme_dir.mkdir(parents=True, exist_ok=True)
    def ref(name):
        suffix = '.app' if name=='Emulsion' else '.xctest'
        return f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target_ids[name]}" BuildableName="{name}{suffix}" BlueprintName="{name}" ReferencedContainer="container:Emulsion.xcodeproj"/>'
    scheme = f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{ref('Emulsion')}</BuildActionEntry></BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES"><Testables><TestableReference skipped="NO">{ref('EmulsionTests')}</TestableReference><TestableReference skipped="NO">{ref('EmulsionUITests')}</TestableReference></Testables></TestAction>
<LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0">{ref('Emulsion')}</BuildableProductRunnable></LaunchAction>
<ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"><BuildableProductRunnable runnableDebuggingMode="0">{ref('Emulsion')}</BuildableProductRunnable></ProfileAction>
<AnalyzeAction buildConfiguration="Debug"/><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/></Scheme>'''
    (scheme_dir/'Emulsion.xcscheme').write_text(scheme, encoding='utf-8')
    info = dict(CFBundleDisplayName='片场 Emulsion', CFBundleIdentifier='$(PRODUCT_BUNDLE_IDENTIFIER)', CFBundleExecutable='$(EXECUTABLE_NAME)',
                CFBundleName='$(PRODUCT_NAME)', CFBundlePackageType='APPL', CFBundleShortVersionString='$(MARKETING_VERSION)', CFBundleVersion='$(CURRENT_PROJECT_VERSION)',
                LSRequiresIPhoneOS=True, UIApplicationSupportsIndirectInputEvents=True,
                UILaunchScreen={}, UISupportedInterfaceOrientations=['UIInterfaceOrientationPortrait','UIInterfaceOrientationPortraitUpsideDown','UIInterfaceOrientationLandscapeLeft','UIInterfaceOrientationLandscapeRight'],
                NSCameraUsageDescription='使用系统相机拍摄照片，将这一帧曝光保存到你的本机数字胶卷。',
                NSPhotoLibraryAddUsageDescription='仅在你点击保存时，将扫描成片添加到系统照片。')
    (ROOT/'App/Info.plist').write_bytes(plistlib.dumps(info, sort_keys=False))
    print('Generated Xcode project:', len(objects), 'objects')

if __name__ == '__main__':
    main()
