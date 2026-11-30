# スマホ描画

`SmartphoneRenderer.pas` は縦・横のスマホ筐体と角丸画面を Windows GDI+ で描画する Delphi ユニットです。`SmartphoneMesh.pas` は AviUtl2 の映像コールバックでスマホの背面・側面を描画します。

## 組み込み

このフォルダのソースとライセンスを利用プロジェクト内へコピーし、`.dpr` に相対パスで登録するか、ユニット検索パスへ追加します。呼び出すユニットの `uses` に `SmartphoneRenderer` を追加します。

```pascal
Renderer := TSmartphoneRenderer.Create;
try
  Bounds := SmartphoneBounds(1920, 1080, SmartphonePortrait, 0, 0, 1.0);
  // Graphics と ScreenImage は呼び出し側が所有。画像なしは nil。
  Renderer.Draw(Graphics, Bounds, SmartphonePortrait,
    $FF303840, $FFFFFFFF, ScreenImage);
finally
  Renderer.Free;
end;
```

- `SmartphoneSize` の既定外形は縦420×820、横820×420。向きは `SmartphonePortrait` (0) または `SmartphoneLandscape` (1)。`SmartphoneBounds` は映像の中心を基準に位置をずらし、倍率1で原寸になります。
- `Draw` は呼び出し側の描画先へ合成し、変換とクリップを元に戻します。画面画像は標準では全面に伸縮し、`ImageRect` を指定すると端末内の原寸座標で領域を指定できます。`RaisedCase := True` 相当の末尾引数で立体ケースを描けます。
- `RenderSurface` は `Clipped` の位置・寸法に対応する透明な 32-bit PARGB 面を返します。通常は配置矩形と映像矩形の交差部分を渡します。返る画像は描画器の所有物なので解放しないでください。次の呼び出しで内容が変わるか再確保されます。自身の描画面を画面画像には渡せません。
- 同じ描画器を複数のスレッドから同時に使わないでください。描画器が開始した GDI+ に依存するオブジェクトは、描画器の破棄前に破棄します。映像との合成は利用側で行います。

## AviUtl2 での3D描画

`SmartphoneMesh.pas` と `SmartphoneRenderer.pas` をコピーし、`Lib/AviUtl2Filter/AviUtl2FilterTypes.pas` の映像コールバック定義を使用します。AviUtl2 2.1.16 以降を対象とします。プロジェクト独自の SDK ユニットを使う場合は、`ExecEffect` までの型とフィールド順を合わせます。

1. `NeedsSmartphoneMesh(Video)` で3D描画の要否を確認します。X軸・Y軸回転、グループ制御、カメラ制御のいずれかが対象です。
2. 呼出側で GDI+ を初期化し、メッシュの `Prepare(PhoneColor)` で筐体のテクスチャを用意します。本体色とテクスチャはインスタンス単位でキャッシュします。
3. 正面の画像を選択した向きで描き、`ReadSmartphonePixels` で非乗算 RGBA へ変換して、`Video^.SetImageData` へ渡します。
4. `TSmartphoneMesh.Draw(Video, Mesh.CasePixels, Orientation)` を呼びます。後続の映像エフェクトを正面画像に適用し、正面・背面・側面をホストの座標系で描きます。成功したら映像コールバックは `0`、通常の画像出力へ任せる場合は `1` を返します。

`Shake` を指定すると筐体全体を PhoneFX と同じ方式で横方向に振動させます。その場合、正面画像の生成時点では振動を加えず、メッシュ側で適用します。横向きでは正面の画像を直立させ、筐体を左へ90度回して側面ボタンや充電口の位置を合わせます。

## 由来

`SYNC_Mine` の筐体描画を抽出した `SYNC_PhotoShot/Source/Lib/Smartphone/SYNC_SmartphoneRenderer.pas` がコピー元です。共通版ではユニット名と向き定数を整理し、`RenderSurface` でも画像領域・立体ケースを選べるようにしています。描画形状と従来の既定動作は維持しています。

`SmartphoneMesh.pas` の移植元は `SYNC_PhoneFX` の `3e9b59000e03a603088367e71196158c8d2bdb34` です。筐体の厚み、背面カメラ、側面ボタン、充電口を引き継ぎ、縦横の切り替えと任意の本体色に対応しました。

Copyright (c) 2026 VRAMの魔術師。ライセンス: [GPL-3.0](LICENSE.SYNC_Mine.txt)。ソースをコピーするときはライセンスと出典を残してください。
