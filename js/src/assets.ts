import { $ } from "bun";
import { mkdir, rm } from "node:fs/promises";
import { basename, join } from "node:path";

async function copyAssets(assetsPaths: string[], destPath: string) {
  await Promise.all(
    assetsPaths.map(async (assetPath) => {
      const fileName = basename(assetPath);
      await Bun.write(join(destPath, fileName), Bun.file(assetPath));
    }),
  );
}

async function clearAssets(destPath: string) {
  await rm(destPath, { recursive: true, force: true });
}

export async function updateAssets(assetsPaths: string[], destPath: string) {
  await clearAssets(destPath);
  await copyAssets(assetsPaths, destPath);
}

// Runs vector_graphics_compiler (a dev dependency of the root package)
// over every SVG in inputDir. The flag variants below disable the
// optimizations that can change rendering, matching upstream output.
async function runVectorGraphicsCompiler(
  inputDir: string,
  outputDir: string,
  workspacePath: string,
  extraArgs: string[],
) {
  await mkdir(outputDir, { recursive: true });

  try {
    await $`dart run vector_graphics_compiler --input-dir ${inputDir} --out-dir ${outputDir} ${extraArgs}`.cwd(
      workspacePath,
    );
  } catch (error) {
    console.error("Error executing vector_graphics_compiler:", error);
  }
}

function reportAssetAboutVec(
  inputDir: string,
  outputDir: string,
  workspacePath: string,
) {
  return runVectorGraphicsCompiler(inputDir, outputDir, workspacePath, [
    "--no-optimize-masks",
    "--no-optimize-clips",
    "--no-optimize-overdraw",
    "--no-tessellate",
  ]);
}

function generateAssetVec(
  inputDir: string,
  outputDir: string,
  workspacePath: string,
) {
  return runVectorGraphicsCompiler(inputDir, outputDir, workspacePath, []);
}

export async function updateAssetsVec(
  assetsDir: string,
  destPath: string,
  logPath: string,
  workspacePath: string,
) {
  await clearAssets(destPath);

  await reportAssetAboutVec(assetsDir, logPath, workspacePath);
  await generateAssetVec(assetsDir, destPath, workspacePath);
}
