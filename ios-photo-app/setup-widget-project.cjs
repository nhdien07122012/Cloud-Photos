const fs = require('fs');
const path = require('path');
const xcode = require('xcode');

const projectPath = path.join(__dirname, 'ios/App/App.xcodeproj/project.pbxproj');
console.log('Đang đọc project.pbxproj tại:', projectPath);

const project = xcode.project(projectPath);
project.parseSync();

const appTargetUuid = project.getFirstTarget().uuid;

// 1. Thêm các file Swift mới vào Target App chính
const appFiles = [
  'App/DownloadActivityAttributes.swift',
  'App/DownloadBackgroundManager.swift',
  'App/LiveActivityPlugin.swift'
];

appFiles.forEach(file => {
  if (!project.hasFile(file)) {
    project.addSourceFile(file, { target: appTargetUuid });
    console.log(`Đã thêm ${file} vào Target App`);
  } else {
    console.log(`File ${file} đã tồn tại trong Target App`);
  }
});

// 2. Tìm hoặc tạo mới Target CloudPhotosWidget (Widget Extension)
const widgetTargetName = 'CloudPhotosWidget';
const widgetBundleId = 'com.diennguyen.cloudphotos.widget';

function findWidgetTarget(p, name) {
  const targets = p.hash.project.objects.PBXNativeTarget || {};
  for (const k in targets) {
    if (k.endsWith('_comment')) continue;
    const t = targets[k];
    const cleanName = (t.name || '').replace(/['"]/g, '');
    const cleanProdName = (t.productName || '').replace(/['"]/g, '');
    if (cleanName === name || cleanProdName === name) {
      return { uuid: k, target: t };
    }
  }
  return null;
}

let foundWidget = findWidgetTarget(project, widgetTargetName);
let widgetTargetUuid = foundWidget ? foundWidget.uuid : null;

if (!widgetTargetUuid) {
  console.log('Tạo mới Target:', widgetTargetName);
  const newTarget = project.addTarget(widgetTargetName, 'app_extension', widgetTargetName, widgetBundleId);
  widgetTargetUuid = newTarget.uuid;
  console.log('Đã tạo thành công Target ID:', widgetTargetUuid);

  // 3. Tạo Sources Build Phase riêng biệt cho Widget Target
  const widgetSources = [
    'App/DownloadActivityAttributes.swift',
    'CloudPhotosWidget/CloudPhotosWidget.swift',
    'CloudPhotosWidget/CloudPhotosWidgetBundle.swift'
  ];
  project.addBuildPhase(widgetSources, 'PBXSourcesBuildPhase', 'Sources', widgetTargetUuid);
  console.log(`Đã thêm Sources Build Phase cho Target ${widgetTargetName}`);

  // 4. Tạo Frameworks Build Phase riêng biệt cho Widget Target
  const widgetFrameworks = ['ActivityKit.framework', 'WidgetKit.framework', 'SwiftUI.framework'];
  project.addBuildPhase(widgetFrameworks, 'PBXFrameworksBuildPhase', 'Frameworks', widgetTargetUuid);
  console.log(`Đã thêm Frameworks Build Phase cho Target ${widgetTargetName}`);
} else {
  console.log(`Target ${widgetTargetName} đã tồn tại (UUID: ${widgetTargetUuid}), giữ nguyên cấu trúc.`);
}

// 5. Cập nhật Build Settings cho cả Target App và Widget Target
const configs = project.pbxXCBuildConfigurationSection();
for (const key in configs) {
  const cfg = configs[key];
  if (cfg && cfg.buildSettings) {
    const pName = (cfg.buildSettings.PRODUCT_NAME || '').replace(/['"]/g, '');
    if (pName === widgetTargetName) {
      cfg.buildSettings.SWIFT_VERSION = '5.0';
      cfg.buildSettings.IPHONEOS_DEPLOYMENT_TARGET = '16.2';
      cfg.buildSettings.TARGETED_DEVICE_FAMILY = '"1,2"';
      cfg.buildSettings.INFOPLIST_FILE = '"CloudPhotosWidget/Info.plist"';
      cfg.buildSettings.PRODUCT_BUNDLE_IDENTIFIER = `"${widgetBundleId}"`;
      cfg.buildSettings.CURRENT_PROJECT_VERSION = '35';
      cfg.buildSettings.MARKETING_VERSION = '1.3.0';
      cfg.buildSettings.CODE_SIGN_STYLE = 'Automatic';
      cfg.buildSettings.SKIP_INSTALL = 'YES';
    } else if (pName === 'App' || cfg.buildSettings.PRODUCT_NAME === undefined) {
      if (cfg.buildSettings.CURRENT_PROJECT_VERSION) {
        cfg.buildSettings.CURRENT_PROJECT_VERSION = '35';
      }
    }
  }
}

// 6. Thêm Target Dependency: App phụ thuộc vào CloudPhotosWidget
try {
  if (!project.hash.project.objects.PBXTargetDependency) {
    project.hash.project.objects.PBXTargetDependency = {};
  }
  if (!project.hash.project.objects.PBXContainerItemProxy) {
    project.hash.project.objects.PBXContainerItemProxy = {};
  }

  const nativeTargets = project.pbxNativeTargetSection();
  const appTarget = nativeTargets[appTargetUuid];
  const currentDeps = appTarget.dependencies || [];
  const alreadyAdded = currentDeps.some(d => {
    const depObj = project.hash.project.objects.PBXTargetDependency?.[d.value];
    return depObj && depObj.target === widgetTargetUuid;
  });
  if (!alreadyAdded) {
    project.addTargetDependency(appTargetUuid, [widgetTargetUuid]);
    console.log('Đã thêm Target Dependency: App -> CloudPhotosWidget');
  } else {
    console.log('Target Dependency App -> CloudPhotosWidget đã có sẵn');
  }
} catch (depErr) {
  console.warn('Cảnh báo khi kiểm tra Target Dependency:', depErr.message);
}

// 7. Đồng bộ file reference chia sẻ giữa App và CloudPhotosWidget
const fileRefs = project.pbxFileReferenceSection();
for (const k in fileRefs) {
  if (k.endsWith('_comment')) continue;
  const ref = fileRefs[k];
  if (ref && ref.path && ref.path.includes('CloudPhotosWidget/DownloadActivityAttributes.swift')) {
    ref.path = '"App/DownloadActivityAttributes.swift"';
    console.log('Đã cập nhật path sang App/DownloadActivityAttributes.swift');
  }
}

// Ghi lại tệp project.pbxproj
fs.writeFileSync(projectPath, project.writeSync());
console.log('✅ Đã cấu hình hoàn tất Widget Extension và lưu project.pbxproj!');
