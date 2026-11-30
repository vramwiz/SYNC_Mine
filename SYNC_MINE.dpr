library SYNC_MINE;

// SYNC_MINE ? AviUtl2 DLL ???

{$ALIGN 8}

uses
  AviUtl2FilterTypes in 'Source\Lib\AviUtl2FilterTypes.pas',
  SYNC_MusicStudio_DarkTheme in 'Source\Lib\SYNC_MusicStudio_DarkTheme.pas',
  PluginFilterTable in 'Source\Lib\FilterTable\PluginFilterTable.pas',
  RTTIPersistent in 'Vendor\AviUtl2PluginLib\Lib\RTTIPersistent\RTTIPersistent.pas',
  RTTIPersistentIni in 'Vendor\AviUtl2PluginLib\Lib\RTTIPersistent\RTTIPersistentIni.pas',
  RTTISectionPersistent in 'Vendor\AviUtl2PluginLib\Lib\RTTIPersistent\RTTISectionPersistent.pas',
  SectionFileManager in 'Vendor\AviUtl2PluginLib\Lib\SectionFileManager\SectionFileManager.pas',
  VectorRendererData in 'Vendor\AviUtl2PluginLib\Lib\VectorRenderer\VectorRendererData.pas',
  VectorRenderer in 'Vendor\AviUtl2PluginLib\Lib\VectorRenderer\VectorRenderer.pas',
  VectorRendererImageList in 'Vendor\AviUtl2PluginLib\Lib\VectorRenderer\VectorRendererImageList.pas',
  SmartphoneRenderer in 'Vendor\AviUtl2PluginLib\Lib\Smartphone\SmartphoneRenderer.pas',
  SmartphoneMesh in 'Vendor\AviUtl2PluginLib\Lib\Smartphone\SmartphoneMesh.pas',
  SYNC_MINE_Conversation in 'Source\Common\Conversation\SYNC_MINE_Conversation.pas',
  SYNC_MINE_Timeline in 'Source\Common\Conversation\SYNC_MINE_Timeline.pas',
  SYNC_MINE_UserSettings in 'Source\Common\Settings\SYNC_MINE_UserSettings.pas',
  SYNC_MINE_CharacterIcons in 'Source\Common\Images\SYNC_MINE_CharacterIcons.pas',
  SYNC_MINE_Renderer in 'Source\Common\Render\SYNC_MINE_Renderer.pas',
  SYNC_MINE_Audio in 'Source\Common\Render\SYNC_MINE_Audio.pas',
  SYNC_MINE_DarkControls in 'Source\Lib\UI\SYNC_MINE_DarkControls.pas',
  ColorPickerColorMath in 'Source\Lib\ColorPicker\ColorPickerColorMath.pas',
  ColorPickerHueBar in 'Source\Lib\ColorPicker\ColorPickerHueBar.pas',
  ColorPickerSVArea in 'Source\Lib\ColorPicker\ColorPickerSVArea.pas',
  SYNC_MINE_PaletteEditor in 'Source\Lib\UI\SYNC_MINE_PaletteEditor.pas',
  SYNC_MINE_MessageInput in 'Source\Lib\UI\SYNC_MINE_MessageInput.pas',
  SYNC_MINE_MessageList in 'Source\Lib\UI\SYNC_MINE_MessageList.pas',
  SYNC_MINE_PhonePreview in 'Source\Lib\UI\SYNC_MINE_PhonePreview.pas',
  SYNC_MINE_SettingsForm in 'Source\Plugin\Filter\SYNC_MINE_SettingsForm.pas',
  SYNC_MINE_TimingEditor in 'Source\Plugin\Filter\SYNC_MINE_TimingEditor.pas',
  SYNC_MINE_FilterPlugin in 'Source\Plugin\Filter\SYNC_MINE_FilterPlugin.pas';

{$R *.res}
{$R 'Vendor\AviUtl2PluginLib\Serif\Chara\SerifCharaVectorResource.RES'}

function InitializePlugin(Version: Cardinal): Byte; cdecl;
begin
  Result := 0;
  try
    if Version < MINE_REQUIRED_VERSION then Exit;
    if not StartMineGraphics then Exit;
    GetMineFilterTable;
    Result := 1;
  except
    StopMineGraphics;
    // Delphi ??? AviUtl2 ? C ???????????????
  end;
end;

procedure UninitializePlugin; cdecl;
begin
  StopMineGraphics;
end;

function RequiredVersion: Cardinal; cdecl;
begin
  Result := MINE_REQUIRED_VERSION;
end;

function GetFilterPluginTable: PFILTER_PLUGIN_TABLE; cdecl;
begin
  Result := nil;
  try
    Result := GetMineFilterTable;
  except
    // ??????????????????????????
  end;
end;

exports
  RequiredVersion name 'RequiredVersion',
  InitializePlugin name 'InitializePlugin',
  UninitializePlugin name 'UninitializePlugin',
  GetFilterPluginTable name 'GetFilterPluginTable';

begin
  System.IsMultiThread := True; // AviUtl2 ??????????? RTL ??????
end.
