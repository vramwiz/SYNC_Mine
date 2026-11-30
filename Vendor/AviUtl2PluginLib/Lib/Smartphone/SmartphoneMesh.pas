unit SmartphoneMesh;

// SYNC_PhoneFX の3D筐体を、AviUtl2 の映像コールバックから描画する。
// 正面は呼出側の画像、背面と側面は本ユニットで生成する。出典は note.md を参照。

interface

uses Winapi.GDIPAPI, Winapi.GDIPOBJ, AviUtl2FilterTypes;

type
  TSmartphoneMesh = class
  private
    FCasePixels: TArray<TPIXEL_RGBA>;
    FPhoneColor: ARGB;
  public
    // 呼出側で GDI+ を初期化する。不透明 RGB ごとに筐体のテクスチャをキャッシュする。
    function Prepare(PhoneColor: ARGB): Boolean;
    // NeedsSmartphoneMesh が True のとき、SetImageData 後に呼ぶ。
    // 後続エフェクトを正面画像へ適用してから各面を描く。
    // True の場合、呼出側の映像コールバックは 0 を返して標準描画を省く。
    class function Draw(Video: PFILTER_PROC_VIDEO; const CasePixels: TArray<TPIXEL_RGBA>;
      Orientation: Integer; Shake: Single = 0): Boolean; static;
    // コールバックへ渡すスナップショット。配列の要素は書き換えない。
    property CasePixels: TArray<TPIXEL_RGBA> read FCasePixels;
  end;

// X/Y 回転またはカメラ／グループ制御のとき、3D描画に必要なSDK関数を確認する。
function NeedsSmartphoneMesh(Video: PFILTER_PROC_VIDEO): Boolean;
// GDI+ から非乗算 RGBA を読み取る。Bitmap は借用、失敗時は False。
function ReadSmartphonePixels(Bitmap: TGPBitmap; var Pixels: TArray<TPIXEL_RGBA>): Boolean;

implementation

uses System.Math, SmartphoneRenderer;

type
  TPhoneEdge = (peRight, peBottom, peLeft, peTop);
  TPhoneQuad = array[0..3] of TVERTEX_TEXTURE;

const
  CaseDepth = 36;
  HalfWidth = SmartphonePortraitWidth / 2;
  HalfHeight = SmartphonePortraitHeight / 2;
  SideStart = SmartphonePortraitWidth + 2;
  SideStride = CaseDepth + 2;
  CaseWidth = SideStart + 4 * SideStride;
  CaseHeight = SmartphonePortraitHeight;
  CaseResource = 'resource:smartphone_mesh_case';
  CornerSteps = 8;

function NeedsSmartphoneMesh(Video: PFILTER_PROC_VIDEO): Boolean;
var
  Output: TOBJECT_IMAGE_PARAM;
begin
  Result := False;
  if (Video = nil) or (Video^.Object_ = nil) then Exit;
  if not Assigned(Video^.DrawPoly) or not Assigned(Video^.CreateImageResource) or
    not Assigned(Video^.SetCullingState) or not Assigned(Video^.SetDefaultAnchor) or
    not Assigned(Video^.ExecEffect) or not Assigned(Video^.GetOutputImageParam) then Exit;
  if Video^.Object_^.Flag and (OBJECT_FLAG_GROUP_TARGET or OBJECT_FLAG_CAMERA_TARGET) <> 0 then
    Exit(True);
  if Video^.GetOutputImageParam(nil, 0, @Output, SizeOf(Output)) <> 0 then
    Result := (Output.RX <> 0) or (Output.RY <> 0);
end;

function ReadSmartphonePixels(Bitmap: TGPBitmap; var Pixels: TArray<TPIXEL_RGBA>): Boolean;
var
  Data: TBitmapData;
  Source: PByte;
  Target: PPIXEL_RGBA;
  X, Y, Width, Height: Integer;
begin
  Result := False;
  if Bitmap = nil then Exit;
  Width := Bitmap.GetWidth;
  Height := Bitmap.GetHeight;
  if (Width <= 0) or (Height <= 0) or (Int64(Width) * Height > High(Integer)) then Exit;
  // GDI+ の BGRA を SDK の RGBA に並べ替える。アルファ値は非乗算のまま渡す。
  if Bitmap.LockBits(MakeRect(0, 0, Width, Height), ImageLockModeRead,
    PixelFormat32bppARGB, Data) <> Ok then Exit;
  try
    SetLength(Pixels, Width * Height);
    for Y := 0 to Height - 1 do
    begin
      Source := PByte(NativeInt(Data.Scan0) + NativeInt(Y) * Data.Stride);
      Target := @Pixels[Y * Width];
      for X := 0 to Width - 1 do
      begin
        Target^.R := Source[2];
        Target^.G := Source[1];
        Target^.B := Source[0];
        Target^.A := Source[3];
        Inc(Source, 4);
        Inc(Target);
      end;
    end;
  finally
    Bitmap.UnlockBits(Data);
  end;
  Result := True;
end;

function StripX(Edge: TPhoneEdge): Integer;
begin
  Result := SideStart + Ord(Edge) * SideStride;
end;

function TSmartphoneMesh.Prepare(PhoneColor: ARGB): Boolean;
var
  Bitmap: TGPBitmap;
  Target: TGPGraphics;
  Brush: TGPSolidBrush;
  Pixels: TArray<TPIXEL_RGBA>;
  Edge: TPhoneEdge;
  X: Integer;
  BackColor, EdgeColor: ARGB;
begin
  PhoneColor := PhoneColor or $FF000000;
  if (Length(FCasePixels) > 0) and (FPhoneColor = PhoneColor) then Exit(True);
  // PhoneFX の3色は元の配色を使用し、他の色は指定色から背面と側面の明度を変える。
  case PhoneColor of
    $FF202428: begin BackColor := $FF30363C; EdgeColor := $FF484F57; end;
    $FFA5ADB6: begin BackColor := $FFC4CCD4; EdgeColor := $FF89949F; end;
    $FF364C6B: begin BackColor := $FF415A7D; EdgeColor := $FF596F8F; end;
  else
    BackColor := SmartphoneCaseTone(PhoneColor, $FFFFFFFF, 20);
    EdgeColor := SmartphoneCaseTone(PhoneColor, $FF303840, 72);
  end;
  Bitmap := TGPBitmap.Create(CaseWidth, CaseHeight, PixelFormat32bppARGB);
  try
    if Bitmap.GetLastStatus <> Ok then Exit(False);
    Target := TGPGraphics.Create(Bitmap);
    try
      Target.Clear(0);
      Target.SetSmoothingMode(SmoothingModeAntiAlias);
      FillSmartphoneRound(Target, 1, 1, SmartphonePortraitWidth - 2, SmartphonePortraitHeight - 2,
        SmartphoneCornerRadius, $FF101418);
      FillSmartphoneRound(Target, 3, 3, SmartphonePortraitWidth - 6, SmartphonePortraitHeight - 6,
        SmartphoneCornerRadius - 2, BackColor);
      FillSmartphoneRound(Target, 31, 36, 143, 154, 23, PhoneColor);
      FillSmartphoneRound(Target, 43, 48, 62, 62, 31, EdgeColor);
      FillSmartphoneRound(Target, 47, 52, 54, 54, 27, $FF10161D);
      FillSmartphoneRound(Target, 60, 65, 28, 28, 14, $FF283C52);
      FillSmartphoneRound(Target, 65, 70, 9, 9, 4.5, $FF708FA9);
      FillSmartphoneRound(Target, 43, 116, 62, 62, 31, EdgeColor);
      FillSmartphoneRound(Target, 47, 120, 54, 54, 27, $FF10161D);
      FillSmartphoneRound(Target, 60, 133, 28, 28, 14, $FF283C52);
      FillSmartphoneRound(Target, 65, 138, 9, 9, 4.5, $FF708FA9);
      FillSmartphoneRound(Target, 125, 66, 23, 23, 11.5, $FFF0E5CC);

      Brush := TGPSolidBrush.Create(EdgeColor);
      try
        for Edge := Low(TPhoneEdge) to High(TPhoneEdge) do
          Target.FillRectangle(Brush, StripX(Edge), 0, CaseDepth, CaseHeight);
      finally
        Brush.Free;
      end;

      X := StripX(peRight);
      FillSmartphoneRound(Target, X + 11, 176, 14, 81, 7, $FF161C23);
      X := StripX(peLeft);
      FillSmartphoneRound(Target, X + 11, CaseHeight - 187, 14, 50, 7, $FF161C23);
      FillSmartphoneRound(Target, X + 11, CaseHeight - 246, 14, 50, 7, $FF161C23);
      X := StripX(peBottom);
      FillSmartphoneRound(Target, X + 9, HalfHeight - 29, 18, 58, 9, PhoneColor);
      FillSmartphoneRound(Target, X + 11, HalfHeight - 26, 14, 52, 7, $FF101418);
      FillSmartphoneRound(Target, X + 17, HalfHeight - 19, 2, 38, 1, $FF727D88);
    finally
      Target.Free;
    end;
    Result := ReadSmartphonePixels(Bitmap, Pixels);
    if Result then
    begin
      FCasePixels := Pixels;
      FPhoneColor := PhoneColor;
    end;
  finally
    Bitmap.Free;
  end;
end;

class function TSmartphoneMesh.Draw(Video: PFILTER_PROC_VIDEO; const CasePixels: TArray<TPIXEL_RGBA>;
  Orientation: Integer; Shake: Single): Boolean;
const
  CornerCenters: array[TPhoneEdge, 0..1] of Single = (
    (HalfWidth - 1 - SmartphoneCornerRadius, 1 - HalfHeight + SmartphoneCornerRadius),
    (HalfWidth - 1 - SmartphoneCornerRadius, HalfHeight - 1 - SmartphoneCornerRadius),
    (1 - HalfWidth + SmartphoneCornerRadius, HalfHeight - 1 - SmartphoneCornerRadius),
    (1 - HalfWidth + SmartphoneCornerRadius, 1 - HalfHeight + SmartphoneCornerRadius));
var
  Front: TPhoneQuad;
  CaseQuads: array[0..4 * (CornerSteps + 1)] of TPhoneQuad;
  Ring: array[TPhoneEdge, 0..CornerSteps] of TGPPointF;
  Edge, NextEdge: TPhoneEdge;
  Step, QuadIndex, Width, Height: Integer;
  Angle, ScaleX, FrontHalfWidth, FrontHalfHeight: Single;

  function Vertex(X, Y, Z, U, V: Single): TVERTEX_TEXTURE;
  begin
    Result.X := X * ScaleX + Shake;
    Result.Y := Y;
    Result.Z := Z;
    Result.U := U;
    Result.V := V;
    Result.Alpha := 1;
  end;

  function CaseVertex(X, Y, Z, U, V: Single): TVERTEX_TEXTURE;
  begin
    // 横向きでは正面上辺が左へ来るように筐体全体を回す。
    if Orientation = SmartphoneLandscape then Result := Vertex(Y, -X, Z, U, V)
    else Result := Vertex(X, Y, Z, U, V);
  end;

  function StripV(Side: TPhoneEdge; const Point: TGPPointF): Single;
  begin
    case Side of
      peRight: Result := HalfHeight + Point.Y;
      peBottom: Result := HalfHeight - Point.X;
      peLeft: Result := HalfHeight - Point.Y;
    else
      Result := HalfHeight + Point.X;
    end;
  end;

  procedure AddStrip(const A, B: TGPPointF; VA, VB: Single);
  var
    UFront, UBack: Single;
  begin
    UFront := (StripX(Edge) + 0.5) / CaseWidth;
    UBack := (StripX(Edge) + CaseDepth - 0.5) / CaseWidth;
    CaseQuads[QuadIndex][0] := CaseVertex(B.X, B.Y, 0, UFront, VB / CaseHeight);
    CaseQuads[QuadIndex][1] := CaseVertex(A.X, A.Y, 0, UFront, VA / CaseHeight);
    CaseQuads[QuadIndex][2] := CaseVertex(A.X, A.Y, CaseDepth, UBack, VA / CaseHeight);
    CaseQuads[QuadIndex][3] := CaseVertex(B.X, B.Y, CaseDepth, UBack, VB / CaseHeight);
    Inc(QuadIndex);
  end;

begin
  if Length(CasePixels) <> CaseWidth * CaseHeight then Exit(False);
  SmartphoneSize(Orientation, Width, Height);
  FrontHalfWidth := Width / 2;
  FrontHalfHeight := Height / 2;
  // 振動を全ての面へ同じように適用する。正面画像は選択した向きで描画済み。
  ScaleX := 1 - 2 * Abs(Shake) / Width;
  Front[0] := Vertex(-FrontHalfWidth, -FrontHalfHeight, 0, 0, 0);
  Front[1] := Vertex(FrontHalfWidth, -FrontHalfHeight, 0, 1, 0);
  Front[2] := Vertex(FrontHalfWidth, FrontHalfHeight, 0, 1, 1);
  Front[3] := Vertex(-FrontHalfWidth, FrontHalfHeight, 0, 0, 1);

  // 背面側からカメラが左上に見えるよう、背面の頂点と UV を対応させる。
  CaseQuads[0][0] := CaseVertex(HalfWidth, -HalfHeight, CaseDepth, 0, 0);
  CaseQuads[0][1] := CaseVertex(-HalfWidth, -HalfHeight, CaseDepth, SmartphonePortraitWidth / CaseWidth, 0);
  CaseQuads[0][2] := CaseVertex(-HalfWidth, HalfHeight, CaseDepth, SmartphonePortraitWidth / CaseWidth, 1);
  CaseQuads[0][3] := CaseVertex(HalfWidth, HalfHeight, CaseDepth, 0, 1);
  for Edge := Low(TPhoneEdge) to High(TPhoneEdge) do
    for Step := 0 to CornerSteps do
    begin
      Angle := (Ord(Edge) - 1 + Step / CornerSteps) * Pi / 2;
      Ring[Edge, Step].X := CornerCenters[Edge, 0] + SmartphoneCornerRadius * Cos(Angle);
      Ring[Edge, Step].Y := CornerCenters[Edge, 1] + SmartphoneCornerRadius * Sin(Angle);
    end;
  QuadIndex := 1;
  for Edge := Low(TPhoneEdge) to High(TPhoneEdge) do
  begin
    for Step := 0 to CornerSteps - 1 do
      AddStrip(Ring[Edge, Step], Ring[Edge, Step + 1], 0.5, 0.5);
    NextEdge := TPhoneEdge((Ord(Edge) + 1) mod 4);
    AddStrip(Ring[Edge, CornerSteps], Ring[NextEdge, 0],
      StripV(Edge, Ring[Edge, CornerSteps]), StripV(Edge, Ring[NextEdge, 0]));
  end;

  Video^.ExecEffect(nil, nil, 0, nil);
  Video^.CreateImageResource(CaseResource, @CasePixels[0], CaseWidth, CaseHeight);
  Video^.SetCullingState(True);
  Result := Video^.DrawPoly(VERTEX_QUAD_TEXTURE, @CaseQuads[0], Length(CaseQuads) * 4,
    CaseResource);
  if Video^.DrawPoly(VERTEX_QUAD_TEXTURE, @Front[0], Length(Front), nil) then Result := True;
  if Result then Video^.SetDefaultAnchor(Width, Height);
end;

end.
