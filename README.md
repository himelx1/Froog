# Froog — Mobile UI/UX Framing & Screen Design

Compact, **Figma-dark only** mobile app for static UI/UX framing, wireframing, and screen layout design. Built with **Flutter** for 60–120 fps GPU-accelerated canvas rendering and automatic APK builds via GitHub Actions.

## Key Features
- **Figma-Dark Theme Only:** `#1E1E1E` canvas, `#2C2C2C` bars/panels, `#383838` inputs, `#444444` hairlines, `#0D99FF` accent, crisp `4px / 6px / 8px` radii, **Poppins** + system sans typography.
- **Customizable Workspace Layout:** Compact `44dp` top bar and `50dp` icon-first bottom bar with reveal-on-demand sheets. Move/swap tool groups between Top and Bottom bars from **Settings**.
- **Anti-Bug Multi-Touch Gestures:** Strict state machine where 2 fingers always own Pan & Pinch-Zoom (`10%–800%`), `28dp` invisible hit targets on resize/rotate handles, `4px` slop threshold before drag, and single undo snapshot pushed on pointer-up.
- **Device Frame Presets:** Pre-loaded screen sizes for **iPhone** (SE → 16 Pro Max), **Tecno** (Spark/Camon/Pova), **Vivo** (Y/V/X), **Oppo** (A/Reno/Find), Tablet, and Custom `W × H`.
- **Dynamic Context Inspector (Zero Dummy Tools):** Adapts to selection (Canvas, Frame, Shape, Text, Image, Icon, Group) with Alignment, Position (`X`/`Y`/`W`/`H`/Rotation/Aspect Lock), Opacity, Uniform & Per-Corner Radius, Solid/Linear/Radial Gradients, Borders/Strokes (solid & dashed), Effects (Drop Shadow, Glow, Blur), and Export (PNG 1x/2x/3x, SVG, JSON).
- **Layers Panel:** Reorder z-index, rename, hide/show, lock/unlock, group/ungroup, duplicate, delete.
- **CDN-First Open-Source Assets:** Only minimal chrome icons are bundled inside the APK. Search & fetch **Lucide**, **Material Symbols**, and **Remix Icons** live from Iconify CDN (cached locally on device), plus **Google Fonts** loaded dynamically with offline fallback.
- **Local-First Projects:** Multi-screen projects saved locally as JSON with Undo/Redo and project import/export.

## Termux → GitHub Actions APK Workflow

```bash
# 1. Unzip Froog into your Termux project folder
mkdir -p froog && cd froog
unzip /sdcard/Download/froog.zip -d .

# 2. Initialize git & push to your GitHub repo
git init
git branch -M main
git add .
git commit -m "Initial Froog mobile UI/UX editor"
git remote add origin https://github.com/<YOUR_USERNAME>/<YOUR_REPO>.git
git push -u origin main
```

Once pushed to `main`, open your repo on GitHub → **Actions** tab → click **Build Froog APK** → download **`froog-release-apk`** (`app-release.apk`).
