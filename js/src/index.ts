import { generateManifest } from "material-icon-theme";
import { join } from "node:path";

import { updateAssetsVec } from "./assets";
import { generateFlutterMaterialIcons } from "./icon";
import { generateFlutterRules } from "./rules";
import { generateFlutterExample } from "./example";
import { generateFlutterLanguageId } from "./language_id";

const manifest = generateManifest();

// This file is at <flutterWorkspace>/js/src/index.ts, regardless of the
// current working directory the script is launched from.
const jsDir = join(import.meta.dir, "..");
const flutterWorkspacePath = join(jsDir, "..");

const iconDir = join(
  jsDir,
  "node_modules",
  "material-icon-theme",
  "icons",
);
const flutterAssetsIconPaths = join(flutterWorkspacePath, "assets", "icons");
console.log(`flutterAssetsIconPaths: ${flutterAssetsIconPaths}`);
const flutterAssetsVecLogPath = join(jsDir, "logs");
await updateAssetsVec(
  iconDir,
  flutterAssetsIconPaths,
  flutterAssetsVecLogPath,
  flutterWorkspacePath,
);

const generateDefinitionPath = join(flutterWorkspacePath, "lib", "icon.g.dart");

await generateFlutterMaterialIcons(
  generateDefinitionPath,
  manifest.iconDefinitions!,
);

const generateLanguageIdPath = join(
  flutterWorkspacePath,
  "lib",
  "language_id.g.dart",
);

await generateFlutterLanguageId(
  generateLanguageIdPath,
  Object.keys(manifest.languageIds!),
);

console.log(`file: ${manifest.file}`);
console.log(`folder: ${manifest.folder}`);
console.log(`folderExpanded: ${manifest.folderExpanded}`);
console.log(`rootFolder: ${manifest.rootFolder}`);

const flutterRulesPath = join(flutterWorkspacePath, "lib", "rules.g.dart");

await generateFlutterRules(
  flutterRulesPath,
  manifest,
  "icon.g.dart",
  "language_id.g.dart",
);

const flutterExamplePath = join(
  flutterWorkspacePath,
  "example",
  "lib",
  "all.g.dart",
);

await generateFlutterExample(
  Object.keys(manifest.iconDefinitions!),
  flutterExamplePath,
);
