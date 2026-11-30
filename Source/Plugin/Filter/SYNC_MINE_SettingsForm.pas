unit SYNC_MINE_SettingsForm;

// 会話・アイコン・基本設定を暗色の3ページで編集し、閉じる操作で確定する。

interface

function EditMineSettings(var JSON: string; var Orientation: Integer; var PhoneColor: Cardinal): Boolean;

implementation

uses
  System.Classes, System.Math, System.SysUtils, System.Types, System.UITypes,
  Winapi.GDIPAPI, Winapi.GDIPOBJ, Winapi.Windows, Winapi.Messages, Winapi.UxTheme, Vcl.ComCtrls, Vcl.Controls, Vcl.Dialogs,
  Vcl.ExtCtrls, Vcl.Forms, Vcl.Graphics, Vcl.Menus, Vcl.StdCtrls,
  SYNC_MusicStudio_DarkTheme, SYNC_MINE_Conversation, SYNC_MINE_CharacterIcons,
  SYNC_MINE_Renderer, SYNC_MINE_UserSettings, SYNC_MINE_DarkControls,
  ColorPickerColorMath, ColorPickerHueBar, ColorPickerSVArea, SYNC_MINE_PaletteEditor,
  SYNC_MINE_MessageInput, SYNC_MINE_MessageList, SYNC_MINE_PhonePreview,
  SYNC_MINE_Timeline, SYNC_MINE_TimingEditor;

type
  TMineDeletedMessage = record
    Index: Integer;
    Value: TMineMessage;
  end;

  TFormMineSettings = class(TForm)
  private
    FData: TMineConversation;
    FHistory: TMineCharacterHistory;
    FBuiltinNames: TStringList;
    FPhoneColor: Cardinal;
    FLoading, FDirty, FNameNeedsApply: Boolean;
    FLayoutReady, FUpdatingLayout: Boolean;
    FPreviewPanel, FPreviewFooter, FPageHost, FIconDetails, FFooter: TPanel;
    FPages: array[0..2] of TPanel;
    FNavigation: TMinePageTabs;
    FMessageScroll: TScrollBox;
    FCloseButton, FAddSpeakerButton, FDeleteSpeakerButton, FIconBrowse, FIconClear: TButton;
    FIconColorSwatch: TPanel;
    FIconHueBar: TColorPickerHueBar;
    FIconColorArea: TColorPickerSVArea;
    FIconCurrentHue: Double;
    FPalette: TMinePaletteEditor;
    FMessageDetails: TPanel;
    FPhotoBrowse, FPhotoClear: TButton;
    FMessageMenuAdd, FMessageMenuDelete, FMessageMenuUp, FMessageMenuDown: TMenuItem;
    FBatchTiming: TButton;
    FSenderLabel, FTimeLabel, FPhotoLabel, FBodyLabel, FKeyboardHint: TLabel;
    FShowTimeLabel, FAppearanceLabel: TLabel;
    FShowTime: TEdit;
    FShowTimeSlider: TMineDarkTrackBar;
    FAppearance: TComboBox;
    FBatchSettings: TMineBatchTiming;
    FDeletedMessages: TArray<TMineDeletedMessage>;
    FCanUndoMessageDelete: Boolean;
    FClosedCommitted: Boolean;
    FResultJSON: string;
    FMessageList: TMineMessageList;
    FSpeakerList: TListBox;
    FTitle, FTime, FPhoto, FIconFile: TEdit;
    FText: TMineMessageMemo;
    FSender, FSide, FName, FOrientation: TComboBox;
    FScale, FIconX, FIconY, FPreviewTime: TTrackBar;
    FPreview: TMinePhonePreview;
    FIconPreview: TPaintBox;
    FPreviewTimeLabel, FStatus, FNameLabel, FSideLabel, FIconFileLabel,
      FScaleLabel, FIconXLabel, FIconYLabel, FIconFrameLabel, FIconColorLabel, FOrientationLabel: TLabel;
    FTimer: TTimer;
    FIconImage: TGPBitmap;
    FIconImageFile: string;
    function LabelAt(Parent: TWinControl; const Caption: string; X, Y: Integer): TLabel;
    function ButtonAt(Parent: TWinControl; const Caption: string; X, Y, W: Integer;
      Click: TNotifyEvent): TButton;
    function EditAt(Parent: TWinControl; X, Y, W: Integer): TEdit;
    function ComboAt(Parent: TWinControl; X, Y, W: Integer): TComboBox;
    function SliderAt(Parent: TWinControl; X, Y, W, Low, High, Value: Integer): TMineDarkTrackBar;
    procedure DrawCombo(Control: TWinControl; Index: Integer; Bounds: TRect; State: TOwnerDrawState);
    procedure DrawMessage(Control: TWinControl; Index: Integer; Bounds: TRect; State: TOwnerDrawState);
    function SpeakerCaption(Index: Integer): string;

    procedure ApplyBatchTiming(Sender: TObject);
    procedure ApplyMessageTime(Sender: TObject);
    procedure MessageTimeKeyPress(Sender: TObject; var Key: Char);
    procedure MessageTimeSliderChanged(Sender: TObject);
    procedure SyncMessageTimeSlider(ShowMS: Integer);
    procedure SetMessageTime(Index, ShowMS: Integer);
    procedure ApplyAppearance(Sender: TObject);
    procedure LoadMessageTiming(Index: Integer);
    function NewMessageTime(Index: Integer): Integer;
    procedure BuildMessagePage(Parent: TWinControl);
    procedure BuildIconPage(Parent: TWinControl);
    procedure BuildSettingsPage(Parent: TWinControl);
    procedure LayoutMessagePage;
    procedure LayoutIconPage;
    procedure LayoutSettingsPage;
    procedure NavigationChanged(Sender: TObject);
    procedure SettingsChanged(Sender: TObject);
    procedure ConversationColorChanged(Sender: TObject);
    procedure IconColorChanged(Sender: TObject);
    procedure IconHueChanged(Sender: TObject);
    procedure RefreshLists(MessageIndex, SpeakerIndex: Integer);
    procedure RefreshMessageList(Index: Integer; PreserveSelection: Boolean = False);
    procedure ApplySelectedSpeaker(Sender: TObject);
    procedure MessageReordered(Sender: TObject; const Indices: TArray<Integer>; Destination: Integer);
    procedure FocusMessageBody;
    procedure InsertMessageAt(Index: Integer; const Value: TMineMessage; AssignTime: Boolean = True);
    procedure RemoveCurrentMessage(PreferPrevious: Boolean);
    procedure MessageInputCommand(Sender: TObject; Command: TMineMessageCommand; var Handled: Boolean);
    procedure MessageListKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    function MessageCaption(Index: Integer): string;
    procedure LoadMessage(Sender: TObject);
    procedure LoadSpeaker(Sender: TObject);
    procedure MessageChanged(Sender: TObject);
    procedure SpeakerChanged(Sender: TObject);
    procedure AddMessage(Sender: TObject);
    procedure DeleteMessage(Sender: TObject);
    procedure MessageContextPopup(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    procedure MoveMessageClick(Sender: TObject);
    procedure MoveMessage(Offset: Integer);
    procedure AddSpeaker(Sender: TObject);
    procedure DeleteSpeaker(Sender: TObject);
    procedure ChoosePhoto(Sender: TObject);
    procedure ClearPhoto(Sender: TObject);
    procedure ChooseIcon(Sender: TObject);
    procedure ClearIcon(Sender: TObject);
    procedure UseCharacter(Sender: TObject);
    procedure CharacterNameExit(Sender: TObject);
    procedure CharacterNamesDropDown(Sender: TObject);
    procedure RememberCharacter;
    procedure RefreshCharacterNames;
    function ChooseImage(out FileName: string): Boolean;
    procedure RefreshIcon;
    procedure PaintIcon(Sender: TObject);
    procedure PreviewMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer;
      MousePos: TPoint; var Handled: Boolean);
    procedure PreviewChanged(Sender: TObject);
    procedure Tick(Sender: TObject);
    procedure CloseSettings(Sender: TObject);
    procedure ConfirmClose(Sender: TObject; var CanClose: Boolean);
    procedure FitToWorkArea;
  protected
    procedure DoShow; override;
    procedure DoAfterMonitorDpiChanged(OldDPI, NewDPI: Integer); override;
    procedure Resize; override;
    procedure MouseWheelHandler(var Message: TMessage); override;
  public
    constructor CreateForConversation(const JSON: string; Orientation: Integer; PhoneColor: Cardinal);
    destructor Destroy; override;
  end;

function TFormMineSettings.LabelAt(Parent: TWinControl; const Caption: string; X, Y: Integer): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := Parent;
  Result.Caption := Caption;
  Result.Left := X;
  Result.Top := Y;
  Result.Font.Color := SYNC_MUSIC_STUDIO_DARK_TEXT_COLOR;
end;

function TFormMineSettings.ButtonAt(Parent: TWinControl; const Caption: string;
  X, Y, W: Integer; Click: TNotifyEvent): TButton;
begin
  Result := TMineDarkButton.Create(Self);
  Result.Parent := Parent;
  Result.SetBounds(X, Y, W, 30);
  Result.Caption := Caption;
  Result.OnClick := Click;
  ApplySyncMusicStudioDarkButton(Result);
end;

function TFormMineSettings.EditAt(Parent: TWinControl; X, Y, W: Integer): TEdit;
begin
  Result := TEdit.Create(Self);
  Result.Parent := Parent;
  Result.SetBounds(X, Y, W, 28);
  ApplySyncMusicStudioDarkEdit(Result);
end;

function TFormMineSettings.ComboAt(Parent: TWinControl; X, Y, W: Integer): TComboBox;
begin
  Result := TComboBox.Create(Self);
  Result.Parent := Parent;
  Result.SetBounds(X, Y, W, 28);
  Result.Style := csDropDownList;
  ApplySyncMusicStudioDarkComboBox(Result, DrawCombo);
end;

function TFormMineSettings.SliderAt(Parent: TWinControl; X, Y, W, Low, High, Value: Integer): TMineDarkTrackBar;
begin
  Result := TMineDarkTrackBar.Create(Self);
  Result.Parent := Parent;
  Result.SetBounds(X, Y, W, 32);
  Result.Min := Low;
  Result.Max := High;
  Result.Position := Value;
  Result.TickStyle := tsNone;
  Result.PageSize := 10;
end;

procedure TFormMineSettings.DrawCombo(Control: TWinControl; Index: Integer; Bounds: TRect;
  State: TOwnerDrawState);
begin
  DrawSyncMusicStudioDarkComboBoxItem(TComboBox(Control), Index, Bounds, State, PixelsPerInch);
end;

function TFormMineSettings.SpeakerCaption(Index: Integer): string;
begin
  if FData.Speakers[Index].Outgoing then Result := '自分｜' else Result := '相手｜';
  Result := IntToStr(Index + 1) + '  ' + Result + FData.Speakers[Index].Name;
end;

procedure TFormMineSettings.DrawMessage(Control: TWinControl; Index: Integer;
  Bounds: TRect; State: TOwnerDrawState);
begin
  FMessageList.PaintMessage(FData, Index, Bounds, State);
end;

procedure TFormMineSettings.LoadMessageTiming(Index: Integer);
var
  Loading: Boolean;
  Appearance: TMineAppearance;
begin
  Loading := FLoading;
  FLoading := True;
  try
    FBatchTiming.Enabled := Length(FData.Messages) > 0;
    FShowTime.Enabled := (Index >= 0) and (FMessageList.SelCount = 1);
    FShowTimeSlider.Enabled := FShowTime.Enabled;
    FAppearance.Enabled := FShowTime.Enabled;
    FShowTime.Clear;
    FShowTime.Modified := False;
    FAppearance.Items.Clear;
    if not FShowTime.Enabled then
    begin
      FShowTimeSlider.Position := 0;
      Exit;
    end;
    FShowTime.Text := MineSecondsText(FData.Messages[Index].ShowMS);
    SyncMessageTimeSlider(FData.Messages[Index].ShowMS);
    FAppearance.Items.AddStrings(['即表示', '短いフェード']);
    if FData.Speakers[FData.Messages[Index].Speaker].Outgoing then
      FAppearance.Items.Add('入力して送信');
    Appearance := FData.Messages[Index].Appearance;
    FAppearance.ItemIndex := Min(Ord(Appearance), FAppearance.Items.Count - 1);
  finally
    FLoading := Loading;
  end;
end;

procedure TFormMineSettings.ApplyMessageTime(Sender: TObject);
var
  Index, ShowMS: Integer;
begin
  if FLoading or not FShowTime.Enabled or not FShowTime.Modified then Exit;
  Index := FMessageList.ActiveIndex;
  if Index < 0 then Exit;
  FShowTime.Modified := False;
  if not TryMineMilliseconds(FShowTime.Text, ShowMS) then
  begin
    FShowTime.Text := MineSecondsText(FData.Messages[Index].ShowMS);
    MessageDlg('表示時刻には、0以上86400未満の秒数を入力してください。', mtError, [mbOK], 0);
    Exit;
  end;
  SetMessageTime(Index, ShowMS);
  SyncMessageTimeSlider(ShowMS);
end;

procedure TFormMineSettings.MessageTimeKeyPress(Sender: TObject; var Key: Char);
begin
  if Key <> #13 then Exit;
  Key := #0;
  ApplyMessageTime(Sender);
end;

procedure TFormMineSettings.SyncMessageTimeSlider(ShowMS: Integer);
var
  Loading: Boolean;
begin
  Loading := FLoading;
  FLoading := True;
  try
    // 範囲をドラッグ中に変えると、同じ位置でも選択時刻がずれる。
    FShowTimeSlider.Max := Min(MINE_MAX_MESSAGE_MS, Max(10000, MinePreviewLimit(FData) + 5000));
    FShowTimeSlider.Position := ShowMS;
  finally
    FLoading := Loading;
  end;
end;

procedure TFormMineSettings.SetMessageTime(Index, ShowMS: Integer);
begin
  FShowTime.Text := MineSecondsText(ShowMS);
  FShowTime.Modified := False;
  if FData.Messages[Index].ShowMS = ShowMS then Exit;
  FData.Messages[Index].ShowMS := ShowMS;
  FMessageList.Invalidate;
  FPreviewTime.Max := MinePreviewLimit(FData);
  FPreviewTime.Position := ShowMS + MINE_FADE_MS;
  FDirty := True;
end;

procedure TFormMineSettings.MessageTimeSliderChanged(Sender: TObject);
var
  Index: Integer;
begin
  if FLoading or not FShowTimeSlider.Enabled then Exit;
  Index := FMessageList.ActiveIndex;
  if Index >= 0 then SetMessageTime(Index, FShowTimeSlider.Position);
end;

procedure TFormMineSettings.ApplyAppearance(Sender: TObject);
var
  Index: Integer;
begin
  if FLoading or not FAppearance.Enabled or (FAppearance.ItemIndex < 0) then Exit;
  Index := FMessageList.ActiveIndex;
  if Index < 0 then Exit;
  FData.Messages[Index].Appearance := TMineAppearance(FAppearance.ItemIndex);
  FPreviewTime.Position := FData.Messages[Index].ShowMS;
  FDirty := True;
end;

procedure TFormMineSettings.ApplyBatchTiming(Sender: TObject);
var
  Indices: TArray<Integer>;
  Count, I, Index: Integer;
begin
  FBatchSettings.SelectedOnly := FMessageList.SelCount > 1;
  if not EditMineTiming(FMessageList.SelCount, FBatchSettings) then Exit;
  if FBatchSettings.SelectedOnly then Indices := FMessageList.SelectedIndices
  else
  begin
    SetLength(Indices, Length(FData.Messages));
    for I := 0 to High(Indices) do Indices[I] := I;
  end;
  Count := Length(Indices);
  if Count = 0 then Exit;
  if FBatchSettings.ChangeTimes and (FBatchSettings.StartMS +
    Int64(Count - 1) * FBatchSettings.IntervalMS > MINE_MAX_MESSAGE_MS) then
  begin
    MessageDlg('最後の表示時刻が24時間を超えます。開始位置か発言間隔を短くしてください。', mtError, [mbOK], 0);
    Exit;
  end;
  for I := 0 to High(Indices) do
  begin
    Index := Indices[I];
    if FBatchSettings.ChangeTimes then
      FData.Messages[Index].ShowMS := FBatchSettings.StartMS + I * FBatchSettings.IntervalMS;
    if FBatchSettings.ChangeAppearance then
      if FData.Speakers[FData.Messages[Index].Speaker].Outgoing then
        FData.Messages[Index].Appearance := FBatchSettings.Outgoing
      else FData.Messages[Index].Appearance := FBatchSettings.Incoming;
  end;
  FPreviewTime.Max := MinePreviewLimit(FData);
  FPreviewTime.Position := FData.Messages[Indices[0]].ShowMS + MINE_FADE_MS;
  LoadMessageTiming(FMessageList.ActiveIndex);
  FMessageList.Invalidate;
  FDirty := True;
end;

function TFormMineSettings.NewMessageTime(Index: Integer): Integer;
var
  Previous, Following: Integer;
begin
  if Length(FData.Messages) = 0 then Exit(MINE_FIRST_MESSAGE_MS);
  if Index = 0 then Exit(Min(MINE_FIRST_MESSAGE_MS, FData.Messages[0].ShowMS div 2));
  Previous := FData.Messages[Index - 1].ShowMS;
  if Index >= Length(FData.Messages) then Exit(Min(MINE_MAX_MESSAGE_MS, Previous + MINE_MESSAGE_INTERVAL_MS));
  Following := FData.Messages[Index].ShowMS;
  Result := (Previous + Following) div 2;
end;

constructor TFormMineSettings.CreateForConversation(const JSON: string; Orientation: Integer;
  PhoneColor: Cardinal);
var
  EditorPanel: TPanel;
  I: Integer;
  Hint: TLabel;
begin
  inherited CreateNew(nil);
  FData := TMineConversation.FromJSON(JSON);
  FBatchSettings.StartMS := MINE_FIRST_MESSAGE_MS;
  FBatchSettings.IntervalMS := MINE_MESSAGE_INTERVAL_MS;
  FBatchSettings.ChangeTimes := True;
  FBatchSettings.ChangeAppearance := True;
  FBatchSettings.Outgoing := maTyping;
  FBatchSettings.Incoming := maFade;
  FHistory := TMineCharacterHistory.Create;
  FHistory.Load;
  FBuiltinNames := TStringList.Create;
  MineCharacterNames(FBuiltinNames);
  FPhoneColor := PhoneColor;
  FLoading := True;
  Caption := 'MINE の設定';
  Position := poScreenCenter;
  ClientWidth := 1040;
  ClientHeight := 740;
  // 配置とフォントを96 DPIで揃え、完成後にまとめて拡大する。
  Font.PixelsPerInch := USER_DEFAULT_SCREEN_DPI;
  Font.IsDPIRelated := True;
  Font.Name := 'Yu Gothic UI';
  Font.Size := 10;
  DoubleBuffered := True;
  OnCloseQuery := ConfirmClose;
  ApplySyncMusicStudioDarkForm(Self);

  FFooter := TPanel.Create(Self);
  FFooter.Parent := Self;
  FFooter.Align := alBottom;
  FFooter.Height := 40;
  FFooter.BevelOuter := bvNone;
  ApplySyncMusicStudioDarkPanel(FFooter);
  Hint := LabelAt(FFooter, '閉じると変更を保存します。', 12, 12);
  Hint.Font.Color := $00B5B5B5;
  FCloseButton := ButtonAt(FFooter, '閉じる', ClientWidth - 110, 5, 98, CloseSettings);
  FCloseButton.Anchors := [akTop, akRight];
  FCloseButton.Cancel := True;

  FPreviewPanel := TPanel.Create(Self);
  FPreviewPanel.Parent := Self;
  FPreviewPanel.Align := alRight;
  FPreviewPanel.Width := 360;
  FPreviewPanel.BevelOuter := bvNone;
  FPreviewPanel.Padding.SetBounds(12, 12, 12, 12);
  ApplySyncMusicStudioDarkPanel(FPreviewPanel);
  FPreviewFooter := TPanel.Create(Self);
  FPreviewFooter.Parent := FPreviewPanel;
  FPreviewFooter.Align := alBottom;
  FPreviewFooter.Height := 92;
  FPreviewFooter.BevelOuter := bvNone;
  ApplySyncMusicStudioDarkPanel(FPreviewFooter);
  FPreviewTimeLabel := LabelAt(FPreviewFooter, 'プレビュー 0.000 秒', 0, 4);
  FPreviewTime := SliderAt(FPreviewFooter, 0, 28, 336, 0, MinePreviewLimit(FData), 0);
  FPreviewTime.PageSize := 100;
  FPreviewTime.OnChange := PreviewChanged;
  FStatus := LabelAt(FPreviewFooter, '', 0, 66);
  FStatus.AutoSize := False;
  FStatus.SetBounds(0, 66, 336, 24);
  FPreview := TMinePhonePreview.Create(Self);
  FPreview.Parent := FPreviewPanel;
  FPreview.Align := alClient;
  FPreview.ShowFrame(0, FPhoneColor);
  OnMouseWheel := PreviewMouseWheel;

  EditorPanel := TPanel.Create(Self);
  EditorPanel.Parent := Self;
  EditorPanel.Align := alClient;
  EditorPanel.BevelOuter := bvNone;
  EditorPanel.Padding.SetBounds(12, 12, 0, 12);
  ApplySyncMusicStudioDarkPanel(EditorPanel);
  FNavigation := TMinePageTabs.Create(Self);
  FNavigation.Parent := EditorPanel;
  FNavigation.Align := alTop;
  FNavigation.Height := 42;
  FNavigation.OnChange := NavigationChanged;
  FPageHost := TPanel.Create(Self);
  FPageHost.Parent := EditorPanel;
  FPageHost.Align := alClient;
  FPageHost.BevelOuter := bvNone;
  ApplySyncMusicStudioDarkPanel(FPageHost);
  for I := 0 to 2 do
  begin
    FPages[I] := TPanel.Create(Self);
    FPages[I].Parent := FPageHost;
    FPages[I].Align := alClient;
    FPages[I].BevelOuter := bvNone;
    ApplySyncMusicStudioDarkPanel(FPages[I]);
  end;
  FMessageScroll := TScrollBox.Create(Self);
  FMessageScroll.Parent := FPages[0];
  FMessageScroll.Align := alClient;
  FMessageScroll.BorderStyle := bsNone;
  FMessageScroll.Color := SYNC_MUSIC_STUDIO_DARK_PANEL_COLOR;
  BuildMessagePage(FMessageScroll);
  BuildIconPage(FPages[1]);
  BuildSettingsPage(FPages[2]);
  FOrientation.ItemIndex := EnsureRange(Orientation, 0, 1);
  FLoading := False;
  RefreshLists(High(FData.Messages), 0);
  NavigationChanged(nil);
  FDirty := True;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 120;
  FTimer.OnTimer := Tick;
  DisableAlign;
  try
    ScaleForPPI(CurrentPPI);
    ClientWidth := ScaleValue(1040);
    ClientHeight := ScaleValue(740);
  finally
    EnableAlign;
  end;
  FLayoutReady := True;
  Resize;
  ActiveControl := FText;
end;

procedure TFormMineSettings.FitToWorkArea;
var
  Area: TRect;
  FitWidth, FitHeight: Integer;
begin
  Area := Monitor.WorkareaRect;
  Constraints.MinWidth := Min(ScaleValue(880), Area.Width);
  Constraints.MinHeight := Min(ScaleValue(500), Area.Height);
  if WindowState <> wsNormal then Exit;
  FitWidth := Min(Width, Area.Width);
  FitHeight := Min(Height, Area.Height);
  SetBounds(EnsureRange(Left, Area.Left, Area.Right - FitWidth),
    EnsureRange(Top, Area.Top, Area.Bottom - FitHeight), FitWidth, FitHeight);
end;

procedure TFormMineSettings.DoShow;
begin
  FitToWorkArea;
  inherited;
  if FNavigation.ActiveIndex = 0 then FocusMessageBody;
end;

procedure TFormMineSettings.DoAfterMonitorDpiChanged(OldDPI, NewDPI: Integer);
begin
  inherited;
  FitToWorkArea;
  Resize;
end;

procedure TFormMineSettings.Resize;
begin
  inherited;
  if not FLayoutReady or FUpdatingLayout or (csDestroying in ComponentState) then Exit;
  FUpdatingLayout := True;
  try
    FPreviewPanel.Width := Min(ScaleValue(360), Max(ScaleValue(180),
      ClientWidth - ScaleValue(660)));
    FPreviewTime.Width := FPreviewFooter.ClientWidth;
    FStatus.Width := FPreviewFooter.ClientWidth;
    FMessageScroll.HorzScrollBar.Margin := ScaleValue(12);
    FMessageScroll.VertScrollBar.Margin := ScaleValue(12);
    LayoutMessagePage;
    LayoutIconPage;
    LayoutSettingsPage;
    FPreview.Invalidate;
    FIconPreview.Invalidate;
  finally
    FUpdatingLayout := False;
  end;
end;

procedure TFormMineSettings.LayoutMessagePage;
var
  Margin, W, H, ListWidth, RightWidth, MemoBottom, PhotoLeft, FieldWidth, SliderLeft: Integer;
begin
  Margin := ScaleValue(12);
  W := FMessageScroll.ClientWidth - Margin * 2;
  H := Max(ScaleValue(500), FMessageScroll.ClientHeight - Margin * 2);
  ListWidth := Min(ScaleValue(220), Max(ScaleValue(132), W div 3));
  RightWidth := Max(ScaleValue(160), W - ListWidth - Margin);
  FMessageList.ItemHeight := ScaleValue(48);
  FMessageList.SetBounds(Margin, Margin, ListWidth, H - ScaleValue(38));
  FBatchTiming.SetBounds(Margin, FMessageList.BoundsRect.Bottom + ScaleValue(8), ListWidth, ScaleValue(30));
  FMessageDetails.SetBounds(Margin + ListWidth + Margin, Margin, RightWidth, H - ScaleValue(66));
  FSenderLabel.SetBounds(0, ScaleValue(4), ScaleValue(48), ScaleValue(20));
  FSender.SetBounds(ScaleValue(56), 0, RightWidth - ScaleValue(56), ScaleValue(28));
  FBodyLabel.SetBounds(0, ScaleValue(40), RightWidth, ScaleValue(20));
  FText.SetBounds(0, ScaleValue(64), RightWidth, FMessageDetails.ClientHeight - ScaleValue(224));
  MemoBottom := FText.BoundsRect.Bottom;
  FTimeLabel.SetBounds(0, MemoBottom + ScaleValue(14), ScaleValue(70), ScaleValue(20));
  FTime.SetBounds(ScaleValue(76), MemoBottom + ScaleValue(10), RightWidth - ScaleValue(76), ScaleValue(28));
  FPhotoLabel.SetBounds(0, MemoBottom + ScaleValue(52), ScaleValue(48), ScaleValue(20));
  FPhoto.Visible := RightWidth >= ScaleValue(260);
  PhotoLeft := ScaleValue(56);
  if FPhoto.Visible then
  begin
    FPhoto.SetBounds(PhotoLeft, MemoBottom + ScaleValue(48), RightWidth - ScaleValue(180), ScaleValue(28));
    PhotoLeft := FPhoto.BoundsRect.Right + ScaleValue(8);
  end;
  FieldWidth := Min(ScaleValue(54), (RightWidth - PhotoLeft - ScaleValue(8)) div 2);
  FPhotoBrowse.SetBounds(PhotoLeft, MemoBottom + ScaleValue(46), FieldWidth, ScaleValue(30));
  FPhotoClear.SetBounds(PhotoLeft + FieldWidth + ScaleValue(8), FPhotoBrowse.Top, FieldWidth, ScaleValue(30));
  FShowTimeLabel.SetBounds(0, MemoBottom + ScaleValue(90), ScaleValue(70), ScaleValue(20));
  FieldWidth := Min(ScaleValue(90), (RightWidth - ScaleValue(84)) div 2);
  FShowTime.SetBounds(ScaleValue(76), MemoBottom + ScaleValue(86), FieldWidth, ScaleValue(28));
  SliderLeft := FShowTime.BoundsRect.Right + ScaleValue(8);
  FShowTimeSlider.SetBounds(SliderLeft, FShowTime.Top, RightWidth - SliderLeft, ScaleValue(28));
  FAppearanceLabel.SetBounds(0, MemoBottom + ScaleValue(128), ScaleValue(70), ScaleValue(20));
  FAppearance.SetBounds(ScaleValue(76), MemoBottom + ScaleValue(124), RightWidth - ScaleValue(76), ScaleValue(28));
  FKeyboardHint.SetBounds(FMessageDetails.Left, FMessageDetails.BoundsRect.Bottom + ScaleValue(8), RightWidth, ScaleValue(58));
end;

procedure TFormMineSettings.LayoutSettingsPage;
var
  Margin, DirectionLeft: Integer;
begin
  Margin := ScaleValue(12);
  DirectionLeft := FPages[2].ClientWidth - Margin - ScaleValue(88);
  FOrientation.SetBounds(DirectionLeft, ScaleValue(8), ScaleValue(88), ScaleValue(28));
  FOrientationLabel.SetBounds(DirectionLeft - ScaleValue(40), ScaleValue(12),
    ScaleValue(32), ScaleValue(20));
  FTitle.SetBounds(ScaleValue(72), ScaleValue(8),
    Max(ScaleValue(60), FOrientationLabel.Left - Margin - ScaleValue(72)), ScaleValue(28));
  FPalette.SetBounds(Margin, ScaleValue(54),
    Max(1, FPages[2].ClientWidth - Margin * 2), Max(1, FPages[2].ClientHeight - ScaleValue(66)));
end;

procedure TFormMineSettings.LayoutIconPage;
var
  Margin, LeftWidth, W, H, Top, Row, ImageSize, SliderLeft, SliderHeight, PickerTop: Integer;
  Compact: Boolean;
begin
  Margin := ScaleValue(12);
  W := FPages[1].ClientWidth;
  H := FPages[1].ClientHeight;
  LeftWidth := Min(ScaleValue(132), Max(ScaleValue(96), W div 4));
  FSpeakerList.SetBounds(Margin, Margin, LeftWidth, Max(ScaleValue(60), H - Margin * 2 - ScaleValue(38)));
  FAddSpeakerButton.SetBounds(Margin, H - Margin - ScaleValue(30),
    (LeftWidth - ScaleValue(8)) div 2, ScaleValue(30));
  FDeleteSpeakerButton.SetBounds(FAddSpeakerButton.BoundsRect.Right + ScaleValue(8),
    FAddSpeakerButton.Top, FAddSpeakerButton.Width, ScaleValue(30));
  FIconDetails.SetBounds(LeftWidth + Margin * 2, Margin,
    Max(ScaleValue(100), W - LeftWidth - Margin * 3), Max(1, H - Margin * 2));
  W := FIconDetails.ClientWidth;
  H := FIconDetails.ClientHeight;
  FNameLabel.SetBounds(0, ScaleValue(8), ScaleValue(68), ScaleValue(20));
  FName.SetBounds(ScaleValue(72), ScaleValue(4), W - ScaleValue(72), ScaleValue(28));
  FSideLabel.SetBounds(0, ScaleValue(44), ScaleValue(68), ScaleValue(20));
  FSide.SetBounds(ScaleValue(72), ScaleValue(40), W - ScaleValue(72), ScaleValue(28));
  Compact := H < ScaleValue(400);
  if Compact then
  begin
    FIconFileLabel.SetBounds(0, ScaleValue(80), ScaleValue(68), ScaleValue(20));
    FIconFile.SetBounds(ScaleValue(72), ScaleValue(76),
      Max(ScaleValue(40), W - ScaleValue(200)), ScaleValue(28));
    FIconBrowse.SetBounds(W - ScaleValue(124), ScaleValue(74), ScaleValue(60), ScaleValue(30));
    FIconClear.SetBounds(W - ScaleValue(60), ScaleValue(74), ScaleValue(60), ScaleValue(30));
    Top := ScaleValue(112);
  end
  else
  begin
    FIconFileLabel.SetBounds(0, ScaleValue(80), W, ScaleValue(20));
    FIconFile.SetBounds(0, ScaleValue(104), Max(ScaleValue(40), W - ScaleValue(128)), ScaleValue(28));
    FIconBrowse.SetBounds(W - ScaleValue(124), ScaleValue(102), ScaleValue(60), ScaleValue(30));
    FIconClear.SetBounds(W - ScaleValue(60), ScaleValue(102), ScaleValue(60), ScaleValue(30));
    Top := ScaleValue(146);
  end;
  Row := Max(ScaleValue(34), Min(ScaleValue(60), (H - Top) div 3));
  // プレビューと、その直下の正方形ピッカーを同じ一辺で収める。
  ImageSize := Max(1, Min(ScaleValue(160), (H - Top - ScaleValue(52)) div 2));
  SliderLeft := Max(ImageSize + ScaleValue(30), ScaleValue(90)) + Margin;
  SliderHeight := Max(ScaleValue(18), Row - ScaleValue(22));
  FIconFrameLabel.SetBounds(0, Top, ImageSize, ScaleValue(20));
  FIconPreview.SetBounds(0, Top + ScaleValue(22), ImageSize, ImageSize);
  FIconColorLabel.SetBounds(0, FIconPreview.BoundsRect.Bottom + ScaleValue(8),
    ScaleValue(48), ScaleValue(20));
  FIconColorSwatch.SetBounds(ScaleValue(52), FIconColorLabel.Top,
    ScaleValue(22), ScaleValue(18));
  PickerTop := FIconColorLabel.Top + ScaleValue(22);
  FIconColorArea.SetBounds(0, PickerTop, ImageSize, ImageSize);
  FIconHueBar.SetBounds(ImageSize + ScaleValue(8), PickerTop, ScaleValue(18), ImageSize);
  FScaleLabel.SetBounds(SliderLeft, Top, W - SliderLeft, ScaleValue(20));
  FScale.SetBounds(SliderLeft, Top + ScaleValue(22), W - SliderLeft, SliderHeight);
  FIconXLabel.SetBounds(SliderLeft, Top + Row, W - SliderLeft, ScaleValue(20));
  FIconX.SetBounds(SliderLeft, Top + Row + ScaleValue(22), W - SliderLeft, SliderHeight);
  FIconYLabel.SetBounds(SliderLeft, Top + Row * 2, W - SliderLeft, ScaleValue(20));
  FIconY.SetBounds(SliderLeft, Top + Row * 2 + ScaleValue(22), W - SliderLeft, SliderHeight);
end;

procedure TFormMineSettings.NavigationChanged(Sender: TObject);
var
  I: Integer;
begin
  FPageHost.DisableAlign;
  try
    for I := 0 to 2 do FPages[I].Visible := I = FNavigation.ActiveIndex;
  finally
    FPageHost.EnableAlign;
  end;
  if FLayoutReady then
  begin
    Resize;
    if FNavigation.ActiveIndex = 0 then ActiveControl := FText;
  end;
end;

destructor TFormMineSettings.Destroy;
begin
  if FTimer <> nil then FTimer.Enabled := False;
  FIconImage.Free;
  FBuiltinNames.Free;
  FHistory.Free;
  inherited;
end;

procedure TFormMineSettings.BuildMessagePage(Parent: TWinControl);
var
  Menu: TPopupMenu;

  function AddMenuItem(const Caption: string; Key: Word; Shift: TShiftState;
    Click: TNotifyEvent): TMenuItem;
  begin
    Result := TMenuItem.Create(Menu);
    Result.Caption := Caption;
    Result.ShortCut := ShortCut(Key, Shift);
    Result.OnClick := Click;
    Menu.Items.Add(Result);
  end;

begin
  FMessageList := TMineMessageList.Create(Self);
  FMessageList.Parent := Parent;
  FMessageList.Style := lbOwnerDrawFixed;
  FMessageList.ItemHeight := 48;
  FMessageList.IntegralHeight := False;
  FMessageList.OnDrawItem := DrawMessage;
  FMessageList.OnClick := LoadMessage;
  FMessageList.OnKeyDown := MessageListKeyDown;
  FMessageList.OnReorder := MessageReordered;
  FMessageList.Hint := '右クリックで発言を操作。Ctrl・Shiftクリックで複数選択し、ドラッグで並べ替えられます。';
  FMessageList.ShowHint := True;
  ApplySyncMusicStudioDarkListBox(FMessageList);
  Menu := TPopupMenu.Create(Self);
  FMessageMenuAdd := AddMenuItem('追加', VK_INSERT, [], AddMessage);
  FMessageMenuDelete := AddMenuItem('削除', VK_DELETE, [], DeleteMessage);
  FMessageMenuUp := AddMenuItem('上へ', VK_UP, [ssCtrl], MoveMessageClick);
  FMessageMenuUp.Tag := -1;
  FMessageMenuDown := AddMenuItem('下へ', VK_DOWN, [ssCtrl], MoveMessageClick);
  FMessageMenuDown.Tag := 1;
  FMessageList.PopupMenu := Menu;
  FMessageList.OnContextPopup := MessageContextPopup;
  FBatchTiming := ButtonAt(Parent, '一括設定…', 0, 0, 100, ApplyBatchTiming);
  FMessageDetails := TPanel.Create(Self);
  FMessageDetails.Parent := Parent;
  FMessageDetails.BevelOuter := bvNone;
  ApplySyncMusicStudioDarkPanel(FMessageDetails);
  FSenderLabel := LabelAt(FMessageDetails, '発言者', 0, 0);
  FSender := ComboAt(FMessageDetails, 0, 0, 200);
  FSender.OnChange := ApplySelectedSpeaker;
  FSender.Hint := 'Ctrl+1〜9で一覧順の発言者に切り替え、そのまま本文を入力できます。';
  FSender.ShowHint := True;
  FTimeLabel := LabelAt(FMessageDetails, '画面時刻', 0, 0);
  FTime := EditAt(FMessageDetails, 0, 0, 100);
  FTime.MaxLength := 32;
  FTime.OnChange := MessageChanged;
  FPhotoLabel := LabelAt(FMessageDetails, '写真', 0, 0);
  FPhoto := EditAt(FMessageDetails, 0, 0, 100);
  FPhoto.ReadOnly := True;
  FPhotoBrowse := ButtonAt(FMessageDetails, '参照', 0, 0, 54, ChoosePhoto);
  FPhotoClear := ButtonAt(FMessageDetails, '解除', 0, 0, 54, ClearPhoto);
  FShowTimeLabel := LabelAt(FMessageDetails, '表示 (秒)', 0, 0);
  FShowTime := EditAt(FMessageDetails, 0, 0, 100);
  FShowTime.MaxLength := 12;
  FShowTime.OnExit := ApplyMessageTime;
  FShowTime.OnKeyPress := MessageTimeKeyPress;
  FShowTimeSlider := SliderAt(FMessageDetails, 0, 0, 100, 0, 10000, 0);
  FShowTimeSlider.UseNativeWheel := False;
  FShowTimeSlider.PageSize := 100;
  FShowTimeSlider.PositionToolTip := ptNone;
  FShowTimeSlider.Hint := 'ホイールで1ミリ秒ずつ調整';
  FShowTimeSlider.ShowHint := True;
  FShowTimeSlider.OnChange := MessageTimeSliderChanged;
  FAppearanceLabel := LabelAt(FMessageDetails, '演出', 0, 0);
  FAppearance := ComboAt(FMessageDetails, 0, 0, 100);
  FAppearance.OnChange := ApplyAppearance;
  FBodyLabel := LabelAt(FMessageDetails, '本文', 0, 0);
  FText := TMineMessageMemo.Create(Self);
  FText.Parent := FMessageDetails;
  FText.MaxLength := 4096;
  FText.ScrollBars := ssVertical;
  FText.WantReturns := True;
  FText.WantTabs := False;
  FText.OnChange := MessageChanged;
  FText.OnCommand := MessageInputCommand;
  ApplySyncMusicStudioDarkMemo(FText);
  FText.TabOrder := 0;
  FSender.TabOrder := 1;
  FTime.TabOrder := 2;
  FPhoto.TabOrder := 3;
  FPhotoBrowse.TabOrder := 4;
  FPhotoClear.TabOrder := 5;
  FShowTime.TabOrder := 6;
  FShowTimeSlider.TabOrder := 7;
  FAppearance.TabOrder := 8;
  FKeyboardHint := LabelAt(Parent, 'Enter 次へ / Shift+Enter 改行 / Ctrl+1〜9 発言者' + sLineBreak +
    '一覧：Insert 追加 / Delete 削除 / Ctrl+↑↓ 並べ替え' + sLineBreak +
    'Ctrl+Z 削除を復元', 0, 0);
  FKeyboardHint.AutoSize := False;
  FKeyboardHint.WordWrap := True;
  FKeyboardHint.Font.Color := $00B5B5B5;
end;

procedure TFormMineSettings.BuildIconPage(Parent: TWinControl);
begin
  FSpeakerList := TListBox.Create(Self);
  FSpeakerList.Parent := Parent;
  FSpeakerList.OnClick := LoadSpeaker;
  ApplySyncMusicStudioDarkListBox(FSpeakerList);
  FAddSpeakerButton := ButtonAt(Parent, '追加', 0, 0, 60, AddSpeaker);
  FDeleteSpeakerButton := ButtonAt(Parent, '削除', 0, 0, 60, DeleteSpeaker);
  FIconDetails := TPanel.Create(Self);
  FIconDetails.Parent := Parent;
  FIconDetails.BevelOuter := bvNone;
  ApplySyncMusicStudioDarkPanel(FIconDetails);
  FNameLabel := LabelAt(FIconDetails, 'キャラ名', 0, 0);
  FName := TMineDarkEditableCombo.Create(Self);
  FName.Parent := FIconDetails;
  FName.SetBounds(0, 0, 200, 28);
  FName.Font.Assign(Font);
  FName.Font.Color := SYNC_MUSIC_STUDIO_DARK_TEXT_COLOR;
  FName.AutoComplete := False;
  FName.DropDownCount := 14;
  FName.MaxLength := 64;
  FName.Hint := '名前を入力、または最近使った名前・既存キャラから選択できます。';
  FName.ShowHint := True;
  RefreshCharacterNames;
  FName.OnChange := SpeakerChanged;
  FName.OnSelect := UseCharacter;
  FName.OnExit := CharacterNameExit;
  FName.OnDropDown := CharacterNamesDropDown;
  FSideLabel := LabelAt(FIconDetails, '自分／相手', 0, 0);
  FSide := ComboAt(FIconDetails, 0, 0, 200);
  FSide.Items.Add('相手側（左）');
  FSide.Items.Add('自分側（右）');
  FSide.OnChange := SpeakerChanged;
  FIconFileLabel := LabelAt(FIconDetails, '画像ファイル', 0, 0);
  FIconFile := EditAt(FIconDetails, 0, 0, 200);
  FIconFile.ReadOnly := True;
  FIconBrowse := ButtonAt(FIconDetails, '参照', 0, 0, 60, ChooseIcon);
  FIconClear := ButtonAt(FIconDetails, '解除', 0, 0, 60, ClearIcon);
  FIconFrameLabel := LabelAt(FIconDetails, 'アイコン枠', 0, 0);
  FIconPreview := TPaintBox.Create(Self);
  FIconPreview.Parent := FIconDetails;
  FIconPreview.OnPaint := PaintIcon;
  FIconColorSwatch := TPanel.Create(Self);
  FIconColorSwatch.Parent := FIconDetails;
  FIconColorSwatch.ParentBackground := False;
  FIconColorSwatch.BevelOuter := bvNone;
  FIconColorLabel := LabelAt(FIconDetails, '背景色', 0, 0);
  FIconColorArea := TColorPickerSVArea.Create(Self);
  FIconColorArea.Parent := FIconDetails;
  FIconColorArea.OnChange := IconColorChanged;
  FIconHueBar := TColorPickerHueBar.Create(Self);
  FIconHueBar.Parent := FIconDetails;
  FIconHueBar.OnChange := IconHueChanged;
  FScaleLabel := LabelAt(FIconDetails, '拡大率', 0, 0);
  FScale := SliderAt(FIconDetails, 0, 0, 160, 10, 1000, 100);
  FScale.OnChange := SpeakerChanged;
  FIconXLabel := LabelAt(FIconDetails, 'X 補正', 0, 0);
  FIconX := SliderAt(FIconDetails, 0, 0, 160, -200, 200, 0);
  FIconX.OnChange := SpeakerChanged;
  FIconYLabel := LabelAt(FIconDetails, 'Y 補正', 0, 0);
  FIconY := SliderAt(FIconDetails, 0, 0, 160, -200, 200, 0);
  FIconY.OnChange := SpeakerChanged;
end;

procedure TFormMineSettings.BuildSettingsPage(Parent: TWinControl);
begin
  LabelAt(Parent, 'トーク名', 12, 12);
  FTitle := EditAt(Parent, 72, 8, 280);
  FTitle.MaxLength := 128;
  FTitle.Text := FData.Title;
  FTitle.OnChange := SettingsChanged;
  FOrientationLabel := LabelAt(Parent, '方向', 364, 12);
  FOrientation := ComboAt(Parent, 404, 8, 88);
  FOrientation.Items.Add('縦向き');
  FOrientation.Items.Add('横向き');
  FOrientation.OnChange := SettingsChanged;
  FPalette := TMinePaletteEditor.Create(Self);
  FPalette.Parent := Parent;
  FPalette.SetPalette(FData.BackgroundColor, FData.TextColor, FData.OutgoingColor,
    FData.IncomingColor, FPhoneColor);
  FPalette.Hint := '自分・相手は吹き出しの背景色、スマホは本体色です。文字色は名前・時刻・既読に適用します。';
  FPalette.ShowHint := True;
  FPalette.OnChange := ConversationColorChanged;
end;

procedure TFormMineSettings.SettingsChanged(Sender: TObject);
begin
  if FLoading then Exit;
  FData.Title := FTitle.Text;
  FDirty := True;
end;

procedure TFormMineSettings.ConversationColorChanged(Sender: TObject);
begin
  if FLoading then Exit;
  case FPalette.ActiveTarget of
    mctBackground: FData.BackgroundColor := FPalette.SelectedColor;
    mctText: FData.TextColor := FPalette.SelectedColor;
    mctOutgoing: FData.OutgoingColor := FPalette.SelectedColor;
    mctIncoming: FData.IncomingColor := FPalette.SelectedColor;
    mctPhone: FPhoneColor := $FF000000 or FPalette.SelectedColor;
  end;
  FDirty := True;
end;

procedure TFormMineSettings.IconColorChanged(Sender: TObject);
var
  I: Integer;
  Color: TColor;
begin
  if FLoading then Exit;
  I := FSpeakerList.ItemIndex;
  if I < 0 then Exit;
  Color := ColorToRGB(FIconColorArea.Color);
  FData.Speakers[I].IconBackground := (Cardinal(GetRValue(Color)) shl 16) or
    (Cardinal(GetGValue(Color)) shl 8) or GetBValue(Color);
  RememberCharacter;
  RefreshIcon;
  FDirty := True;
end;

procedure TFormMineSettings.IconHueChanged(Sender: TObject);
var
  Saturation, Value: Double;
begin
  if FLoading then Exit;
  FIconCurrentHue := ColorHue(FIconHueBar.Color);
  ColorToSv(FIconColorArea.Color, Saturation, Value);
  FIconColorArea.BaseColor := FIconHueBar.Color;
  FIconColorArea.Color := HsvToColor(FIconCurrentHue, Saturation, Value);
  IconColorChanged(Sender);
end;
function TFormMineSettings.MessageCaption(Index: Integer): string;
var
  Summary: string;
begin
  Summary := FData.Messages[Index].Text.Replace(#13, ' ').Replace(#10, ' ');
  if FData.Messages[Index].PhotoFile <> '' then Summary := '[写真] ' + Summary;
  Result := Format('%d  %s  %s', [Index + 1,
    FData.Speakers[FData.Messages[Index].Speaker].Name, Copy(Summary, 1, 72)]);
end;

procedure TFormMineSettings.RefreshMessageList(Index: Integer; PreserveSelection: Boolean);
var
  I, PreviousTop: Integer;
  Selection: TArray<Integer>;
begin
  PreviousTop := FMessageList.TopIndex;
  if PreserveSelection then Selection := FMessageList.SelectedIndices;
  FLoading := True;
  FMessageList.Items.BeginUpdate;
  try
    FMessageList.Clear;
    for I := 0 to High(FData.Messages) do FMessageList.Items.Add(MessageCaption(I));
    if PreserveSelection then
    begin
      FMessageList.SetSelection(Selection, Index);
      if FMessageList.Items.Count > 0 then FMessageList.TopIndex := Min(PreviousTop, FMessageList.Items.Count - 1);
    end
    else FMessageList.SelectOnly(Min(Max(0, Index), High(FData.Messages)));
    FPreviewTime.Max := MinePreviewLimit(FData);
  finally
    FMessageList.Items.EndUpdate;
    FLoading := False;
  end;
  if PreserveSelection then LoadMessageTiming(Index)
  else LoadMessage(nil);
  FDirty := True;
end;

procedure TFormMineSettings.ApplySelectedSpeaker(Sender: TObject);
var I, Active: Integer;
begin
  if FLoading or (FSender.ItemIndex < 0) then Exit;
  Active := FMessageList.ActiveIndex;
  for I in FMessageList.SelectedIndices do FData.Messages[I].Speaker := FSender.ItemIndex;
  FCanUndoMessageDelete := False;
  RefreshMessageList(Active, True);
end;

procedure TFormMineSettings.MessageReordered(Sender: TObject; const Indices: TArray<Integer>; Destination: Integer);
var Selection: TArray<Integer>;
begin
  Selection := ReorderMineMessages(FData.Messages, Indices, Destination);
  if Length(Selection) = 0 then Exit;
  FDeletedMessages := nil;
  FCanUndoMessageDelete := False;
  RefreshMessageList(Selection[0]);
  FMessageList.SetSelection(Selection, Selection[0]);
  LoadMessage(nil);
  if FMessageList.CanFocus then FMessageList.SetFocus;
end;

procedure TFormMineSettings.FocusMessageBody;
begin
  if not FText.CanFocus then Exit;
  FText.SetFocus;
  FText.SelStart := Length(FText.Text);
  FText.SelLength := 0;
  FText.Perform(EM_SCROLLCARET, 0, 0);
end;

procedure TFormMineSettings.InsertMessageAt(Index: Integer; const Value: TMineMessage; AssignTime: Boolean);
var
  I, Count: Integer;
  Message: TMineMessage;
begin
  Count := Length(FData.Messages);
  if Count >= MINE_MAX_MESSAGES then
  begin
    MessageBeep(MB_ICONINFORMATION);
    Exit;
  end;
  Index := EnsureRange(Index, 0, Count);
  Message := Value;
  if AssignTime then Message.ShowMS := NewMessageTime(Index);
  SetLength(FData.Messages, Count + 1);
  for I := Count downto Index + 1 do FData.Messages[I] := FData.Messages[I - 1];
  FData.Messages[Index] := Message;
  FCanUndoMessageDelete := False;
  RefreshMessageList(Index);
  FocusMessageBody;
end;

procedure TFormMineSettings.RemoveCurrentMessage(PreferPrevious: Boolean);
var
  I, Count: Integer;
begin
  if FMessageList.SelCount > 1 then Exit;
  I := FMessageList.ActiveIndex;
  if I < 0 then Exit;
  Count := Length(FDeletedMessages);
  if Count = 32 then
  begin
    Delete(FDeletedMessages, 0, 1);
    Dec(Count);
  end;
  SetLength(FDeletedMessages, Count + 1);
  FDeletedMessages[Count].Index := I;
  FDeletedMessages[Count].Value := FData.Messages[I];
  Delete(FData.Messages, I, 1);
  FCanUndoMessageDelete := True;
  if PreferPrevious then Dec(I);
  RefreshMessageList(Max(0, I));
  FocusMessageBody;
end;

procedure TFormMineSettings.MessageInputCommand(Sender: TObject; Command: TMineMessageCommand;
  var Handled: Boolean);
var
  I: Integer;
  Value: TMineMessage;
  Deleted: TMineDeletedMessage;
begin
  Handled := True;
  I := FMessageList.ActiveIndex;
  case Command of
    mmNext:
      begin
        if FMessageList.SelCount > 1 then
        begin
          FMessageList.SelectOnly(I);
          LoadMessage(nil);
          FocusMessageBody;
          Exit;
        end;
        if (I >= 0) and (FData.Messages[I].Text.Trim = '') and (FData.Messages[I].PhotoFile = '') then
        begin
          if I < High(FData.Messages) then
          begin
            FMessageList.SelectOnly(I + 1);
            LoadMessage(nil);
          end;
          FocusMessageBody;
          Exit;
        end;
        Value := Default(TMineMessage);
        Value.Speaker := Max(0, FSender.ItemIndex);
        if I < 0 then I := High(FData.Messages);
        InsertMessageAt(I + 1, Value);
      end;
    mmPrevious, mmFollowing:
      if Length(FData.Messages) > 0 then
      begin
        if Command = mmPrevious then Dec(I) else Inc(I);
        FMessageList.SelectOnly(EnsureRange(I, 0, High(FData.Messages)));
        LoadMessage(nil);
        FocusMessageBody;
      end;
    mmDeletePrevious:
      if (I >= 0) and (FData.Messages[I].PhotoFile = '') then RemoveCurrentMessage(True);
    mmDeleteFollowing: RemoveCurrentMessage(False);
    mmSpeaker1..mmSpeaker9:
      begin
        I := Ord(Command) - Ord(mmSpeaker1);
        if I >= Length(FData.Speakers) then Exit;
        FSender.ItemIndex := I;
        ApplySelectedSpeaker(FSender);
        // 本文の読み直しや末尾移動をせず、選択範囲とカーソル位置を保つ。
        if FMessageList.SelCount > 1 then
        begin
          if FMessageList.CanFocus then FMessageList.SetFocus;
        end
        else if FText.CanFocus then FText.SetFocus;
      end;
    mmRestoreDeleted:
      begin
        Handled := FCanUndoMessageDelete and (Length(FDeletedMessages) > 0) and
          (Length(FData.Messages) < MINE_MAX_MESSAGES);
        if not Handled then Exit;
        Deleted := FDeletedMessages[High(FDeletedMessages)];
        SetLength(FDeletedMessages, Length(FDeletedMessages) - 1);
        InsertMessageAt(Deleted.Index, Deleted.Value, False);
        FCanUndoMessageDelete := Length(FDeletedMessages) > 0;
      end;
  end;
end;

procedure TFormMineSettings.MessageListKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  Handled: Boolean;
begin
  if (Shift = [ssCtrl]) and
    (((Key >= Ord('1')) and (Key <= Ord('9'))) or ((Key >= VK_NUMPAD1) and (Key <= VK_NUMPAD9))) then
  begin
    if Key >= VK_NUMPAD1 then
      MessageInputCommand(Sender, TMineMessageCommand(Ord(mmSpeaker1) + Key - VK_NUMPAD1), Handled)
    else MessageInputCommand(Sender, TMineMessageCommand(Ord(mmSpeaker1) + Key - Ord('1')), Handled);
    Key := 0;
  end
  else if (Key = VK_RETURN) and (Shift = []) then
  begin
    FMessageList.SelectOnly(FMessageList.ActiveIndex);
    LoadMessage(nil);
    FocusMessageBody;
    Key := 0;
  end
  else if (Key = VK_INSERT) and (Shift = []) then
  begin
    AddMessage(nil);
    Key := 0;
  end
  else if (Key = VK_DELETE) and (Shift = []) then
  begin
    DeleteMessage(nil);
    Key := 0;
  end
  else if (Key = VK_BACK) and (Shift = []) then
  begin
    RemoveCurrentMessage(True);
    if FMessageList.CanFocus then FMessageList.SetFocus;
    Key := 0;
  end
  else if (Key = Ord('Z')) and (Shift = [ssCtrl]) then
  begin
    MessageInputCommand(Sender, mmRestoreDeleted, Handled);
    if Handled then Key := 0;
  end
  else if (Shift = [ssCtrl]) and ((Key = VK_UP) or (Key = VK_DOWN)) then
  begin
    if Key = VK_UP then MoveMessage(-1) else MoveMessage(1);
    Key := 0;
  end;
end;

procedure TFormMineSettings.RefreshLists(MessageIndex, SpeakerIndex: Integer);
var
  I: Integer;
  Selection: TArray<Integer>;
begin
  Selection := FMessageList.SelectedIndices;
  FLoading := True;
  try
    FMessageList.Items.BeginUpdate;
    FSpeakerList.Items.BeginUpdate;
    try
      FMessageList.Clear;
      for I := 0 to High(FData.Messages) do FMessageList.Items.Add(MessageCaption(I));
      FSpeakerList.Clear;
      FSender.Clear;
      for I := 0 to High(FData.Speakers) do
      begin
        FSpeakerList.Items.Add(SpeakerCaption(I));
        FSender.Items.Add(SpeakerCaption(I));
      end;
      if Length(Selection) > 0 then FMessageList.SetSelection(Selection, MessageIndex)
      else FMessageList.SelectOnly(Min(MessageIndex, High(FData.Messages)));
      FSpeakerList.ItemIndex := EnsureRange(SpeakerIndex, 0, High(FData.Speakers));
      FPreviewTime.Max := MinePreviewLimit(FData);
    finally
      FSpeakerList.Items.EndUpdate;
      FMessageList.Items.EndUpdate;
    end;
  finally
    FLoading := False;
  end;
  LoadMessage(nil);
  LoadSpeaker(nil);
  FDirty := True;
end;

procedure TFormMineSettings.LoadMessage(Sender: TObject);
var
  I, J, Speaker: Integer;
  Multiple: Boolean;
begin
  I := FMessageList.ActiveIndex;
  Multiple := FMessageList.SelCount > 1;
  Speaker := Max(0, FSender.ItemIndex);
  FLoading := True;
  try
    FText.Enabled := True;
    FText.ReadOnly := Multiple;
    FSender.Enabled := True;
    FTime.Enabled := (I >= 0) and not Multiple;
    FPhotoBrowse.Enabled := not Multiple;
    FPhotoClear.Enabled := not Multiple;
    if Multiple then FBodyLabel.Caption := '本文（複数選択中）' else FBodyLabel.Caption := '本文';
    FText.Clear;
    FPhoto.Clear;
    FTime.Clear;
    FSender.ItemIndex := Min(Speaker, High(FData.Speakers));
    FPreviewTime.Position := 0;
    if I >= 0 then
    begin
      FText.Text := FData.Messages[I].Text;
      FText.SelStart := Length(FText.Text);
      FPhoto.Text := FData.Messages[I].PhotoFile;
      FTime.Text := FData.Messages[I].TimeText;
      FSender.ItemIndex := FData.Messages[I].Speaker;
      for J in FMessageList.SelectedIndices do
        if FData.Messages[J].Speaker <> FData.Messages[I].Speaker then
        begin
          FSender.ItemIndex := -1;
          Break;
        end;
      if (FData.Messages[I].Text.Trim = '') and (FData.Messages[I].PhotoFile = '') then
        FPreviewTime.Position := Max(0, FData.Messages[I].ShowMS - 1)
      else FPreviewTime.Position := FData.Messages[I].ShowMS + MINE_FADE_MS;
    end;
    FPhoto.Hint := FPhoto.Text;
    FPhoto.ShowHint := True;
    FPhotoBrowse.Hint := FPhoto.Text;
    FPhotoBrowse.ShowHint := True;
  finally
    FLoading := False;
  end;
  LoadMessageTiming(I);
  FPreview.Invalidate;
end;

procedure TFormMineSettings.LoadSpeaker(Sender: TObject);
var
  I: Integer;
begin
  I := FSpeakerList.ItemIndex;
  if I < 0 then Exit;
  if FData.Speakers[I].CharacterName <> '' then
    FData.Speakers[I].IconFile := MineCharacterIconFile(FData.Speakers[I].CharacterName);
  FLoading := True;
  try
    FName.Text := FData.Speakers[I].Name;
    FSide.ItemIndex := Ord(FData.Speakers[I].Outgoing);
    FIconFile.Text := FData.Speakers[I].IconFile;
    FNameNeedsApply := False;
    FScale.Position := Round(FData.Speakers[I].IconScale);
    FIconX.Position := Round(FData.Speakers[I].IconX);
    FIconY.Position := Round(FData.Speakers[I].IconY);
  finally
    FLoading := False;
  end;
  if Sender <> nil then RememberCharacter;
  RefreshIcon;
end;

procedure TFormMineSettings.MessageChanged(Sender: TObject);
var
  I, ShowMS: Integer;
begin
  if FLoading or (FMessageList.SelCount > 1) then Exit;
  I := FMessageList.ActiveIndex;
  FCanUndoMessageDelete := False;
  if (I < 0) and (FText.Text <> '') then
  begin
    I := Length(FData.Messages);
    if I >= MINE_MAX_MESSAGES then Exit;
    ShowMS := NewMessageTime(I);
    SetLength(FData.Messages, I + 1);
    FData.Messages[I] := Default(TMineMessage);
    FData.Messages[I].Speaker := Max(0, FSender.ItemIndex);
    FData.Messages[I].ShowMS := ShowMS;
    FMessageList.Items.Add('');
    FMessageList.SelectOnly(I);
    FTime.Enabled := True;
    FPreviewTime.Max := MinePreviewLimit(FData);
    FPreviewTime.Position := ShowMS + MINE_FADE_MS;
    LoadMessageTiming(I);
  end;
  if I >= 0 then
  begin
    if FSender.ItemIndex >= 0 then FData.Messages[I].Speaker := FSender.ItemIndex;
    FData.Messages[I].Text := FText.Text;
    FData.Messages[I].TimeText := FTime.Text;
    FMessageList.Items[I] := MessageCaption(I);
    FMessageList.SelectOnly(I);
    if (FPreviewTime.Position < FData.Messages[I].ShowMS) and
      ((Trim(FText.Text) <> '') or (FData.Messages[I].PhotoFile <> '')) then
      FPreviewTime.Position := FData.Messages[I].ShowMS + MINE_FADE_MS;
  end;
  FPhoto.Hint := FPhoto.Text;
  FPhotoBrowse.Hint := FPhoto.Text;
  FDirty := True;
end;

procedure TFormMineSettings.SpeakerChanged(Sender: TObject);
var
  I, Selected: Integer;
begin
  if FLoading then Exit;
  I := FSpeakerList.ItemIndex;
  if I < 0 then Exit;
  FData.Speakers[I].Name := FName.Text;
  FData.Speakers[I].Outgoing := FSide.ItemIndex = 1;
  FData.Speakers[I].IconScale := FScale.Position;
  FData.Speakers[I].IconX := FIconX.Position;
  FData.Speakers[I].IconY := FIconY.Position;
  if Sender = FName then FNameNeedsApply := True
  else RememberCharacter;
  FLoading := True;
  try
    Selected := FSender.ItemIndex;
    FSpeakerList.Items[I] := SpeakerCaption(I);
    FSender.Items[I] := SpeakerCaption(I);
    FSender.ItemIndex := Selected;
    RefreshMessageList(FMessageList.ActiveIndex, True);
  finally
    FLoading := False;
  end;
  RefreshIcon;
  FDirty := True;
end;

procedure TFormMineSettings.MessageContextPopup(Sender: TObject; MousePos: TPoint;
  var Handled: Boolean);
var
  Index, Hit: Integer;
  SingleMessage: Boolean;
begin
  if FMessageList.CanFocus then FMessageList.SetFocus;
  if not InvalidPoint(MousePos) then
  begin
    Hit := FMessageList.ItemAtPos(MousePos, True);
    if (Hit >= 0) and not FMessageList.Selected[Hit] then
    begin
      FMessageList.SelectOnly(Hit);
      LoadMessage(nil);
    end;
  end;
  Index := FMessageList.ActiveIndex;
  SingleMessage := (Index >= 0) and (FMessageList.SelCount = 1);
  FMessageMenuAdd.Enabled := (FMessageList.SelCount <= 1) and (Length(FData.Messages) < MINE_MAX_MESSAGES);
  FMessageMenuDelete.Enabled := SingleMessage;
  FMessageMenuUp.Enabled := SingleMessage and (Index > 0);
  FMessageMenuDown.Enabled := SingleMessage and (Index < High(FData.Messages));
end;

procedure TFormMineSettings.AddMessage(Sender: TObject);
var
  Index: Integer;
  Value: TMineMessage;
begin
  if FMessageList.SelCount > 1 then Exit;
  Index := FMessageList.ActiveIndex;
  if Index < 0 then Index := High(FData.Messages);
  Value := Default(TMineMessage);
  Value.Speaker := Max(0, FSender.ItemIndex);
  InsertMessageAt(Index + 1, Value);
end;

procedure TFormMineSettings.DeleteMessage(Sender: TObject);
begin
  RemoveCurrentMessage(False);
  if FMessageList.CanFocus then FMessageList.SetFocus;
end;

procedure TFormMineSettings.MoveMessageClick(Sender: TObject);
begin
  MoveMessage(TMenuItem(Sender).Tag);
end;

procedure TFormMineSettings.MoveMessage(Offset: Integer);
var
  Index, Target: Integer;
begin
  if FMessageList.SelCount <> 1 then Exit;
  Index := FMessageList.ActiveIndex;
  Target := Index + Offset;
  if (Index < 0) or (Target < 0) or (Target > High(FData.Messages)) then Exit;
  // ドラッグと同様に移動先の表示時刻を保つ。
  MessageReordered(FMessageList, [Index], Target + Ord(Offset > 0));
end;

procedure TFormMineSettings.AddSpeaker(Sender: TObject);
var
  I: Integer;
begin
  I := Length(FData.Speakers);
  if I >= MINE_MAX_SPEAKERS then Exit;
  SetLength(FData.Speakers, I + 1);
  FData.Speakers[I] := Default(TMineSpeaker);
  FData.Speakers[I].Name := '発言者 ' + IntToStr(I + 1);
  FData.Speakers[I].IconScale := 100;
  FData.Speakers[I].IconBackground := MINE_DEFAULT_ICON_BACKGROUND;
  RefreshLists(FMessageList.ActiveIndex, I);
end;

procedure TFormMineSettings.DeleteSpeaker(Sender: TObject);
var
  I, J: Integer;
begin
  I := FSpeakerList.ItemIndex;
  if (I < 0) or (Length(FData.Speakers) <= 1) then Exit;
  for J := 0 to High(FData.Messages) do
    if FData.Messages[J].Speaker = I then
    begin
      MessageDlg('この発言者は会話で使用中です。先にメッセージの発言者を変更してください。',
        mtInformation, [mbOK], 0);
      Exit;
    end;
  FDeletedMessages := nil;
  FCanUndoMessageDelete := False;
  Delete(FData.Speakers, I, 1);
  for J := 0 to High(FData.Messages) do
    if FData.Messages[J].Speaker > I then Dec(FData.Messages[J].Speaker);
  RefreshLists(FMessageList.ActiveIndex, I);
end;

function TFormMineSettings.ChooseImage(out FileName: string): Boolean;
var
  Dialog: TOpenDialog;
  Image: TGPBitmap;
begin
  Result := False;
  Dialog := TOpenDialog.Create(Self);
  try
    Dialog.Filter := '画像ファイル|*.png;*.jpg;*.jpeg;*.bmp;*.gif|すべてのファイル|*.*';
    Dialog.Options := [ofFileMustExist, ofPathMustExist, ofEnableSizing];
    if not Dialog.Execute then Exit;
    Image := LoadMinePicture(Dialog.FileName);
    try
      if Image = nil then
      begin
        MessageDlg('この画像を読み込めません。画像形式とサイズを確認してください。', mtError, [mbOK], 0);
        Exit;
      end;
      FileName := ExpandFileName(Dialog.FileName);
      Result := True;
    finally
      Image.Free;
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TFormMineSettings.ChoosePhoto(Sender: TObject);
var
  FileName: string;
  I: Integer;
begin
  I := FMessageList.ActiveIndex;
  if (I < 0) or not ChooseImage(FileName) then Exit;
  FData.Messages[I].PhotoFile := FileName;
  FPhoto.Text := FileName;
  MessageChanged(nil);
end;

procedure TFormMineSettings.ClearPhoto(Sender: TObject);
var
  I: Integer;
begin
  I := FMessageList.ActiveIndex;
  if I < 0 then Exit;
  FData.Messages[I].PhotoFile := '';
  FPhoto.Clear;
  MessageChanged(nil);
end;

procedure TFormMineSettings.ChooseIcon(Sender: TObject);
var
  FileName: string;
  I: Integer;
begin
  I := FSpeakerList.ItemIndex;
  if (I < 0) or not ChooseImage(FileName) then Exit;
  FData.Speakers[I].IconFile := FileName;
  FData.Speakers[I].CharacterName := '';
  FIconFile.Text := FileName;
  RememberCharacter;
  RefreshIcon;
  FDirty := True;
end;

procedure TFormMineSettings.ClearIcon(Sender: TObject);
var
  I: Integer;
begin
  I := FSpeakerList.ItemIndex;
  if I < 0 then Exit;
  FData.Speakers[I].IconFile := '';
  FData.Speakers[I].CharacterName := '';
  FIconFile.Clear;
  RememberCharacter;
  RefreshIcon;
  FDirty := True;
end;

procedure TFormMineSettings.UseCharacter(Sender: TObject);
var
  I: Integer;
  Name: string;
  Profile: TMineSpeaker;
begin
  if FLoading then Exit;
  I := FSpeakerList.ItemIndex;
  Name := Trim(FName.Text);
  if (I < 0) or (Name = '') then Exit;
  try
    if FHistory.Find(Name, Profile) then
    begin
      Profile.Outgoing := FData.Speakers[I].Outgoing;
      FData.Speakers[I] := Profile;
    end
    else
    begin
      FData.Speakers[I].Name := Name;
      if FBuiltinNames.IndexOf(Name) >= 0 then
      begin
        FData.Speakers[I].IconFile := MineCharacterIconFile(Name);
        FData.Speakers[I].CharacterName := Name;
        FData.Speakers[I].IconScale := 100;
        FData.Speakers[I].IconX := 0;
        FData.Speakers[I].IconY := 0;
      end;
    end;
    FNameNeedsApply := False;
    RememberCharacter;
    RefreshCharacterNames;
    LoadSpeaker(nil);
    SpeakerChanged(nil);
    RefreshIcon;
    FDirty := True;
  except
    on E: Exception do MessageDlg(E.Message, mtError, [mbOK], 0);
  end;
end;

procedure TFormMineSettings.CharacterNameExit(Sender: TObject);
begin
  if FNameNeedsApply then UseCharacter(Sender);
end;

procedure TFormMineSettings.CharacterNamesDropDown(Sender: TObject);
begin
  RefreshCharacterNames;
end;

procedure TFormMineSettings.RememberCharacter;
var
  I: Integer;
begin
  I := FSpeakerList.ItemIndex;
  if (I >= 0) and not FNameNeedsApply and (FData.Speakers[I].Name.Trim <> '') then
    FHistory.Remember(FData.Speakers[I]);
end;

procedure TFormMineSettings.RefreshCharacterNames;
var
  Text: string;
  Loading: Boolean;
begin
  Text := FName.Text;
  Loading := FLoading;
  FLoading := True;
  try
    FHistory.FillNames(FName.Items, FBuiltinNames);
    FName.Text := Text;
  finally
    FLoading := Loading;
  end;
end;

procedure TFormMineSettings.RefreshIcon;
var
  Color: Cardinal;
  Hue, Saturation, Value: Double;
begin
  if FIconFile.Text <> FIconImageFile then
  begin
    FreeAndNil(FIconImage);
    FIconImageFile := FIconFile.Text;
    FIconImage := LoadMinePicture(FIconImageFile);
  end;
  FScaleLabel.Caption := Format('拡大率 %d%%', [FScale.Position]);
  FIconXLabel.Caption := Format('X 補正 %d%%', [FIconX.Position]);
  FIconYLabel.Caption := Format('Y 補正 %d%%', [FIconY.Position]);
  FIconFile.Hint := FIconFile.Text;
  FIconFile.ShowHint := True;
  Color := FData.Speakers[FSpeakerList.ItemIndex].IconBackground;
  FIconColorSwatch.Color := RGB((Color shr 16) and $FF, (Color shr 8) and $FF, Color and $FF);
  ColorToHsv(FIconColorSwatch.Color, Hue, Saturation, Value);
  if (Saturation > 0.000001) and (Value > 0) then FIconCurrentHue := Hue;
  FIconHueBar.Color := HsvToColor(FIconCurrentHue, 1, 1);
  FIconColorArea.BaseColor := FIconHueBar.Color;
  FIconColorArea.Color := FIconColorSwatch.Color;
  FIconColorSwatch.Hint := '#' + IntToHex(Color, 6);
  FIconColorSwatch.ShowHint := True;
  FIconPreview.Invalidate;
end;

procedure TFormMineSettings.PaintIcon(Sender: TObject);
var
  Target: TGPGraphics;
  Size, Margin: Integer;
begin
  FIconPreview.Canvas.Brush.Color := $00404040;
  FIconPreview.Canvas.FillRect(FIconPreview.ClientRect);
  Margin := ScaleValue(6);
  Size := Min(FIconPreview.Width, FIconPreview.Height) - Margin * 2;
  Target := TGPGraphics.Create(FIconPreview.Canvas.Handle);
  try
    Target.SetSmoothingMode(SmoothingModeAntiAlias);
    Target.SetInterpolationMode(InterpolationModeHighQualityBicubic);
    DrawMineIcon(Target, FIconImage, MakeRect(Single(Margin), Single(Margin), Single(Size), Single(Size)),
      FScale.Position, FIconX.Position, FIconY.Position, 255,
      FData.Speakers[FSpeakerList.ItemIndex].IconBackground);
  finally
    Target.Free;
  end;
end;

procedure TFormMineSettings.MouseWheelHandler(var Message: TMessage);
var
  Wheel: TCMMouseWheel absolute Message;
begin
  // Windowsがフォーカス中の欄に送ったホイールも、スライダー上なら時刻調整に使う。
  if (FShowTimeSlider <> nil) and FShowTimeSlider.Enabled and (Wheel.WheelDelta <> 0) and
    (FindVCLWindow(SmallPointToPoint(Wheel.Pos)) = FShowTimeSlider) then
  begin
    ApplyMessageTime(FShowTime);
    FShowTimeSlider.Position := FShowTimeSlider.Position +
      Sign(Wheel.WheelDelta) * FShowTimeSlider.LineSize;
    Message.Result := 1;
  end
  else inherited;
end;

procedure TFormMineSettings.PreviewMouseWheel(Sender: TObject; Shift: TShiftState;
  WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
begin
  Handled := FPreview.ZoomAt(FPreview.ScreenToClient(MousePos), WheelDelta);
end;

procedure TFormMineSettings.PreviewChanged(Sender: TObject);
var
  Visible: Integer;
  Message: TMineMessage;
begin
  FPreviewTimeLabel.Caption := 'プレビュー ' + MineSecondsText(FPreviewTime.Position) + ' 秒';
  Visible := 0;
  for Message in FData.Messages do
    if Message.ShowMS <= FPreviewTime.Position then Inc(Visible);
  FStatus.Caption := Format('%d / %d 件表示', [Visible, Length(FData.Messages)]);
  if Sender = FOrientation then FDirty := True;
  FPreview.ShowFrame(FPreviewTime.Position, FPhoneColor);
end;

procedure TFormMineSettings.Tick(Sender: TObject);
begin
  if not FDirty then Exit;
  FDirty := False;
  try
    FPreview.Prepare(FData, FOrientation.ItemIndex);
    PreviewChanged(nil);
  except
    on E: Exception do FStatus.Caption := E.Message;
  end;
end;

procedure TFormMineSettings.CloseSettings(Sender: TObject);
begin
  Close;
end;

procedure TFormMineSettings.ConfirmClose(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := FClosedCommitted;
  if CanClose then Exit;
  try
    CharacterNameExit(nil);
    ApplyMessageTime(nil);
    FData.Validate;
    if FNameNeedsApply then Exit;
    FResultJSON := FData.ToJSON;
    RememberCharacter;
    FHistory.Save;
    FClosedCommitted := True;
    CanClose := True;
  except
    on E: Exception do MessageDlg(E.Message, mtError, [mbOK], 0);
  end;
end;

function EditMineSettings(var JSON: string; var Orientation: Integer; var PhoneColor: Cardinal): Boolean;
var
  Form: TFormMineSettings;
begin
  Form := TFormMineSettings.CreateForConversation(JSON, Orientation, PhoneColor);
  try
    Form.ShowModal;
    Result := Form.FClosedCommitted;
    if Result then
    begin
      JSON := Form.FResultJSON;
      Orientation := Form.FOrientation.ItemIndex;
      PhoneColor := Form.FPhoneColor;
    end;
  finally
    Form.Free;
  end;
end;

end.
