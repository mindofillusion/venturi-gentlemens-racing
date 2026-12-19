#include <Misc.au3>
#include "affichage.au3"
#include <GUIConstantsEx.au3>
#include <GuiListView.au3>
#include <MsgBoxConstants.au3>
#include <GuiComboBox.au3>
Opt('MustDeclareVars',1)
Global $path='',$count=0,$selected=0,$dirty=False,$lanes[256],$curve[256],$slope[256],$hazard[256][4],$flags[256],$timeline[256],$colors[27]
Global $gui=GUICreate('Venturi   /   Atelier des circuits',1120,680)
GUISetBkColor(0xEEF2F4)
GUISetFont(9,400,0,"Segoe UI",$gui)
_GDIPlus_Startup()
Global $onMap=True,$savedTerrain='', $detailEnd, $board
Global $toggle=GUICtrlCreateButton("Tableau",989,10,118,28)
Global $backBtn=GUICtrlCreateButton("Annuler",793,10,90,28), $redoBtn=GUICtrlCreateButton("Rétablir",888,10,92,28)
Global $open=GUICtrlCreateButton('Ouvrir',12,10,75,27),$save=GUICtrlCreateButton('Enregistrer sous…',95,10,125,27),$preview=GUICtrlCreateButton('Aperçu en piste',230,10,125,27)
Global $paletteButton=GUICtrlCreateButton('Couleurs',365,10,90,27)
Global $header=GUICtrlCreateLabel('Ouvrir un brouillon VTC',470,16,315,20)
Global $warn=GUICtrlCreateLabel('Apercu du trace et exports ROM du ciel ou des passages de voies.',12,48,500,20)
GUICtrlSetState($warn,$GUI_HIDE)
Global $legend=GUICtrlCreateLabel('Bleu : courbure negative  Orange : positive  Rouge : segment choisi',510,48,475,20)
Global $table=GUICtrlCreateListView('Segment|Courbure|Pente|Obstacle 1|Obstacle 2|Obstacle 3|Obstacle 4|Voies',12,105,970,350)
For $i=0 To 7
 _GUICtrlListView_SetColumnWidth($table,$i,117)
Next
Global $chooseLabel=GUICtrlCreateLabel('Segment',12,475,65,20),$choose=GUICtrlCreateInput('0',80,470,55,25),$go=GUICtrlCreateButton('Selectionner',145,469,95,27)
Global $curveLabel=GUICtrlCreateLabel('Courbure -6 a +6',265,475,120,20),$curveIn=GUICtrlCreateInput('0',390,470,55,25)
Global $slopeLabel=GUICtrlCreateLabel('Pente -3 a +3',470,475,100,20),$slopeIn=GUICtrlCreateInput('0',575,470,55,25)
Global $terrainLabel=GUICtrlCreateLabel('Paysage 0 a 9',660,475,100,20),$terrain=GUICtrlCreateInput('0',770,470,55,25),$landscapeButton=GUICtrlCreateButton('Choisir',840,469,95,27)
Global $hazIn[4],$pickHaz[4]
For $i=0 To 3
 GUICtrlCreateLabel('Obstacle ' & ($i+1),12+$i*210,520,80,20)
 $hazIn[$i]=GUICtrlCreateInput('0000',95+$i*210,515,75,25)
 $pickHaz[$i]=GUICtrlCreateButton('...',174+$i*210,515,32,25)
Next
Global $apply=GUICtrlCreateButton('Appliquer au segment',12,555,170,28)
Global $help=GUICtrlCreateLabel('Codes hexadecimaux : 0000 vide, 82xx portique ; autres types deja presents sur le circuit.',12,600,795,20)
Global $help2=GUICtrlCreateLabel('Le generateur controle les limites et le nombre de portiques avant de produire un apercu.',12,626,950,20)
Global $skyRom=GUICtrlCreateButton('Exporter ROM - ciel solo',205,555,205,28)
Global $lanesLabel=GUICtrlCreateLabel('Voies en entree',434,562,100,20),$lanesIn=GUICtrlCreateCombo('',539,555,62,25,3)
GUICtrlSetData($lanesIn,'1|2|3|4','4')
Global $laneRom=GUICtrlCreateButton('Exporter ROM du circuit',630,555,190,28)
Global $tunnel=GUICtrlCreateCheckbox('Tunnel de Saint-Cloud',828,554,155,28),$oldTunnel=False
Global $forest=GUICtrlCreateCheckbox('Bois de Saint-Cloud',828,582,155,25),$oldForest=False
GUICtrlSetState($forest,$GUI_DISABLE)
GUICtrlSetState($tunnel,$GUI_DISABLE)
GUICtrlSetState($forest,$GUI_HIDE)
GUICtrlSetState($tunnel,$GUI_HIDE)
Global $structureButton=GUICtrlCreateButton('Ouvrages…',828,554,150,28)
Global $hedgeButton=GUICtrlCreateCheckbox("Haies latérales",985,554,129,28)
$detailEnd=$hedgeButton
For $id=$warn To $detailEnd
 GUICtrlSetState($id,$GUI_HIDE)
Next
#include "placement-ui.au3"
#include "plan.au3"
Global $cancelPlan=GUICtrlCreateDummy()
Global $keysPlan[1][2]=[["{ESC}",$cancelPlan]]
GUISetAccelerators($keysPlan,$gui)
_InitMap()
If $CmdLine[0]=4 And $CmdLine[1]="--selftest-fond" Then
 If Not _Load($CmdLine[2]) Then Exit 30
 Local $originCurve=_CurveList(),$originWork=_WorkText()
 If Not _SetFond($CmdLine[3]) Then Exit 31
 _GDIPlus_ImageSaveToFile($mapBmp,$CmdLine[4]&".avant.png")
 If Not _SuggestFond(False,True) Then Exit 32
 Local $newRoad=_CurveList()
 If $newRoad=$originCurve Or $originWork<>_WorkText() Then Exit 33
 _GDIPlus_ImageSaveToFile($mapBmp,$CmdLine[4]&".png")
 _StepHistory(True)
 If _CurveList()<>$originCurve Then Exit 34
 _StepHistory(False)
 If _CurveList()<>$newRoad Then Exit 35
 If Not _Save($CmdLine[4]) Or Not _Load($CmdLine[4]) Then Exit 36
 If _CurveList()<>$newRoad Or $originWork<>_WorkText() Or $fondImg Then Exit 37
 Exit 0
EndIf
If $CmdLine[0]=3 And $CmdLine[1]='--selftest-ferme' Then
 If Not _Load($CmdLine[2]) Or Not $isClosed Or _WorkText()="" Or _MixedNote()<>"" Then Exit 21
 Local $originalWorks=_WorkText(),$hedgeState=GUICtrlRead($hedgeButton),$testObj=$hazard[69][0]
 $lanes[1]=2
 If _MixedNote()="" Then Exit 22
 $lanes[1]=4
 If Not _Save($CmdLine[3]) Or Not _Load($CmdLine[3]) Or _MixedNote()<>"" Then Exit 23
 If _WorkText()<>$originalWorks Or GUICtrlRead($hedgeButton)<>$hedgeState Or $hazard[69][0]<>$testObj Then Exit 24
 Exit 0
EndIf
If $CmdLine[0]=3 And $CmdLine[1]='--selftest-mixte' Then
 If Not _Load($CmdLine[2]) Or Not _ChangedObjects() Or _WorkText()="" Or _MixedNote()<>"" Then Exit 11
 Local $testRows=_WorkText()
 If Not _Save($CmdLine[3]) Or Not _Load($CmdLine[3]) Or _WorkText()<>$testRows Or Not _ChangedObjects() Then Exit 12
 If _MixedNote()<>"" Then Exit 13
 Exit 0
EndIf
GUICtrlSetState($preview,$GUI_HIDE)
GUICtrlSetState($skyRom,$GUI_HIDE)
GUICtrlSetState($laneRom,$GUI_HIDE)
GUISetState(@SW_SHOW,$gui)
If $CmdLine[0]=3 And $CmdLine[1]='--selftest-ouvrages' Then
 If Not _Load($CmdLine[2]) Then Exit 3
 Local $expectedRows=$structureRows
 If $expectedRows='' Or Not _Save($CmdLine[3]) Then Exit 4
 If Not _Load($CmdLine[3]) Or $structureRows<>$expectedRows Then Exit 5
 Exit 0
EndIf
If $CmdLine[0]=3 And $CmdLine[1]='--selftest' Then
 If Not _Load($CmdLine[2]) Then Exit 3
 $selected=20
 _Fields()
 GUICtrlSetData($curveIn,$curve[20]+1)
 If Not _Commit() Or Not _Save($CmdLine[3]) Then Exit 4
 Exit 0
EndIf
If $CmdLine[0]=3 And $CmdLine[1]='--selftest-voies' Then
 If Not _Load($CmdLine[2]) Then Exit 3
 $selected=20
 _Fields()
 GUICtrlSendMsg($lanesIn,0x14E,2,0)
 If Not _HasPending() Or Not _Commit() Or Not _Save($CmdLine[3]) Then Exit 4
 If Not _Load($CmdLine[3]) Or $lanes[20]<>3 Then Exit 5
 Exit 0
EndIf
If $CmdLine[0]=3 And $CmdLine[1]='--selftest-tunnel' Then
 If Not _Load($CmdLine[2]) Then Exit 3
 Local $want=Not $oldTunnel
 If $want Then
  GUICtrlSetState($tunnel,$GUI_CHECKED)
 Else
  GUICtrlSetState($tunnel,$GUI_UNCHECKED)
 EndIf
 If Not _HasPending() Or Not _Commit() Or Not _Save($CmdLine[3]) Then Exit 4
 If Not _Load($CmdLine[3]) Or $oldTunnel<>$want Then Exit 5
 Exit 0
EndIf
If $CmdLine[0]=3 And $CmdLine[1]='--selftest-foret' Then
 If Not _Load($CmdLine[2]) Then Exit 3
 Local $wantForest=Not $oldForest
 If $wantForest Then
  GUICtrlSetState($forest,$GUI_CHECKED)
 Else
  GUICtrlSetState($forest,$GUI_UNCHECKED)
 EndIf
 If Not _HasPending() Or Not _Commit() Or Not _Save($CmdLine[3]) Then Exit 4
 If Not _Load($CmdLine[3]) Or $oldForest<>$wantForest Then Exit 5
 Exit 0
EndIf
If $CmdLine[0]=1 Then
 If Not _Load($CmdLine[1]) Then MsgBox($MB_ICONERROR,"Circuit","Impossible de charger le fichier VTC.")
ElseIf $CmdLine[0]=0 Then
 _Load(@ScriptDir & "\..\Traces\03-Ouest-parisien.vtc")
EndIf
_DrawBoard()
While True
 Local $msg=GUIGetMsg()
 Switch $msg
  Case 0
   _PlanHover()
  Case $cancelPlan,$GUI_EVENT_SECONDARYDOWN
   If $onMap And $count Then
    _PlanMode($modePlan)
    _DrawBoard()
   EndIf
  Case $toggle
   If $path='' Or _Commit() Then _ViewMode()
  Case $board
   Local $mouse=GUIGetCursorInfo($gui)
   If IsArray($mouse) And $onMap And $count Then _MapClick($mouse[0]-12,$mouse[1]-50)
  Case $backBtn,$redoBtn
   If $count And _Commit() Then _StepHistory($msg=$backBtn)
  Case $mapWork
   If $count Then
    _PlanMode($modePlan)
    _Structures()
    _DrawBoard()
   EndIf
  Case $mapLand
   If $count Then
    _Landscapes()
    _DrawBoard()
   EndIf
  Case $mapPrev,$mapNext
   If $count Then
    $focusPlan=Mod($selected+$count+1-2*Int($msg=$mapPrev),$count)
    _SelectPiece($focusPlan)
   EndIf
  Case $fondBtn
   _PanelFond()
  Case $loopView
   _DrawBoard()
  Case $mapZoom
   $focusPlan=$selected
   $zoomed=Not $zoomed
   _DrawBoard()
  Case $mapPaint
   If $modePlan Then _PlanMode(0)
   $stamping=Not $stamping
   If $count Then
    $stampC=$curve[$selected]
    $stampS=$slope[$selected]
    $stampL=$lanes[$selected]
   EndIf
   _DrawBoard()
  Case $GUI_EVENT_CLOSE
   If ($dirty Or _HasPending()) And MsgBox(BitOR($MB_YESNO,$MB_ICONWARNING),'Modifications','Fermer sans enregistrer ?')<>$IDYES Then ContinueLoop
   ExitLoop
  Case $open
   If ($dirty Or _HasPending()) And MsgBox(BitOR($MB_YESNO,$MB_ICONWARNING),'Modifications','Ouvrir sans enregistrer ?')<>$IDYES Then ContinueLoop
   Local $f=FileOpenDialog('Ouvrir un brouillon',@ScriptDir & '\..\Traces','Brouillon circuit (*.vtc)',1)
   If Not @error Then
    If Not _Load($f) Then MsgBox($MB_ICONERROR,'Erreur','Brouillon invalide.')
   EndIf
  Case $table
   If $path='' Then ContinueLoop
   Local $row=_GUICtrlListView_GetNextItem($table)
   If $row>=0 And $row<$count And $row<>$selected Then
    If _Commit() Then
     $selected=$row
     _Fields()
     _Timeline()
    EndIf
   EndIf
  Case $hedgeButton
   $dirty=True
  Case $structureButton
   If $path<>'' And _Commit() Then _Structures()
  Case $landscapeButton
   If $path<>'' Then _Landscapes()
  Case $paletteButton
   If $path<>'' Then _Palette()
   _DrawBoard()
  Case $go
   If $path='' Then ContinueLoop
   If Not _Commit() Then ContinueLoop
   Local $s=GUICtrlRead($choose)
   If Not StringRegExp($s,'^[0-9]{1,3}$') Or Number($s)>=$count Then
    MsgBox($MB_ICONERROR,'Segment','Numero de segment invalide.')
   Else
    $selected=Number($s)
    _Fields()
    _Timeline()
   EndIf
  Case $apply
   If $path<>'' Then _Commit()
  Case $save
   If $path='' Or Not _Commit() Then ContinueLoop
   Local $f=FileSaveDialog('Enregistrer le brouillon',@ScriptDir & '\..\Traces','Brouillon circuit (*.vtc)',18)
   If Not @error Then
    If StringRight(StringLower($f),4)<>'.vtc' Then $f &= '.vtc'
    If _Save($f) Then
     $savedTerrain=GUICtrlRead($terrain)
     _BoardName()
    Else
     MsgBox($MB_ICONERROR,'Erreur','Enregistrement impossible.')
    EndIf
   EndIf
  Case Else
   If Not $onMap And $msg>0 And $count Then
    Local $hitRow=_GUICtrlListView_GetNextItem($table)
    If $hitRow>=0 And $hitRow<$count And $hitRow<>$selected Then
     If _Commit() Then _SelectPiece($hitRow)
    EndIf
   EndIf
   If $path<>'' And $msg>0 Then
    For $j=0 To 3
     If $msg=$pickHaz[$j] Then _PickHazard($j)
    Next
    For $i=0 To $count-1
     If $msg=$timeline[$i] And $i<>$selected Then
      If _Commit() Then
       $selected=$i
       _Fields()
       _Timeline()
      EndIf
      ExitLoop
     EndIf
    Next
   EndIf
 EndSwitch
WEnd
_IndexArt(-1)
_VRelease($board)
_GDIPlus_GraphicsDispose($mapG)
_GDIPlus_BitmapDispose($mapBmp)
_DropFond()
_GDIPlus_Shutdown()
GUIDelete($gui)

Func _Load($f)
 If IniRead($f,'projet','format','')<>'VTC1-DRAFT' Then Return False
 Local $n=Number(IniRead($f,'projet','segments','0'))
 If $n<1 Or $n>256 Then Return False
 Local $newLanes[256],$newColors[27],$newCurve[256],$newSlope[256],$newHazard[256][4],$newFlags[256]
 Local $packedColors=IniRead($f,'projet','couleurs','')
 If Not StringRegExp($packedColors,'^[0-9A-Fa-f]{81}$') Then Return False
 For $i=0 To 26
  $newColors[$i]=StringUpper(StringMid($packedColors,$i*3+1,3))
 Next
 For $i=0 To $n-1
  Local $v=StringSplit(IniRead($f,'segments','s' & StringFormat('%03d',$i),''),',',2)
  If UBound($v)<>7 Or Not StringRegExp($v[0],'^-?[0-9]+$') Or Not StringRegExp($v[1],'^-?[0-9]+$') Or Not StringRegExp($v[6],'^[0-9]+$') Then Return False
  Local $laneText=IniRead($f,'voies','s' & StringFormat('%03d',$i),'4')
  If Not StringRegExp($laneText,'^[1-4]$') Then Return False
  $newLanes[$i]=Number($laneText)
  $newCurve[$i]=Number($v[0])
  $newSlope[$i]=Number($v[1])
  For $j=0 To 3
   If Not StringRegExp($v[2+$j],'^[0-9A-Fa-f]{4}$') Then Return False
   $newHazard[$i][$j]=StringUpper($v[2+$j])
  Next
  $newFlags[$i]=Number($v[6])
 Next
 For $i=0 To 26
  $colors[$i]=$newColors[$i]
 Next
 For $i=0 To $n-1
  $lanes[$i]=$newLanes[$i]
  $curve[$i]=$newCurve[$i]
  $slope[$i]=$newSlope[$i]
  $flags[$i]=$newFlags[$i]
  For $j=0 To 3
   $hazard[$i][$j]=$newHazard[$i][$j]
  Next
 Next
 For $i=0 To 255
  If $timeline[$i]<>0 Then GUICtrlDelete($timeline[$i])
  $timeline[$i]=0
 Next
 _IndexArt(Int(IniRead($f,"projet","index","-1")))
 _CatalogPlan($f)
 GUICtrlSetState($hedgeButton, $isClosed ? $GUI_ENABLE : $GUI_DISABLE)
 GUICtrlSetState($hedgeButton, ($isClosed And IniRead($f,"circuit_ferme","haies","0")="1") ? $GUI_CHECKED : $GUI_UNCHECKED)
 _LoadStructures($f)
 $oldForest=IniRead($f,'foret','saint_cloud','0')='1'
 GUICtrlSetState($forest,$GUI_UNCHECKED)
 $oldTunnel=IniRead($f,'tunnel','saint_cloud','0')='1'
 GUICtrlSetState($tunnel,$GUI_UNCHECKED)
 If IniRead($f,'projet','index','')='0' Then
  GUICtrlSetState($forest,$GUI_ENABLE)
  If $oldForest Then GUICtrlSetState($forest,$GUI_CHECKED)
  GUICtrlSetState($tunnel,$GUI_ENABLE)
  If $oldTunnel Then GUICtrlSetState($tunnel,$GUI_CHECKED)
 Else
  $oldForest=False
  GUICtrlSetState($forest,$GUI_DISABLE)
  $oldTunnel=False
  GUICtrlSetState($tunnel,$GUI_DISABLE)
 EndIf
 _DropFond()
 $path=$f
 $count=$n
 $selected=0
 $dirty=False
 $savedTerrain=IniRead($f,'projet','paysage','0')
 GUICtrlSetData($terrain,$savedTerrain)
 $histPos=0
 $histN=0
 $stamping=False
 $zoomed=False
 _BoardName()
 _Refresh()
 _Fields()
 _Timeline()
 Return True
EndFunc
Func _Fields()
 GUICtrlSendMsg($lanesIn,0x14E,$lanes[$selected]-1,0)
 GUICtrlSetData($choose,$selected)
 GUICtrlSetData($curveIn,$curve[$selected])
 GUICtrlSetData($slopeIn,$slope[$selected])
 For $j=0 To 3
  GUICtrlSetData($hazIn[$j],$hazard[$selected][$j])
 Next
EndFunc
Func _HasPending()
 If $path='' Then Return False
 If (GUICtrlRead($forest)=$GUI_CHECKED)<>$oldForest Then Return True
 If (GUICtrlRead($tunnel)=$GUI_CHECKED)<>$oldTunnel Then Return True
 If Number(GUICtrlRead($lanesIn))<>$lanes[$selected] Then Return True
 If GUICtrlRead($curveIn)<>String($curve[$selected]) Or GUICtrlRead($slopeIn)<>String($slope[$selected]) Or GUICtrlRead($terrain)<>$savedTerrain Then Return True
 For $j=0 To 3
  If StringUpper(GUICtrlRead($hazIn[$j]))<>$hazard[$selected][$j] Then Return True
 Next
 Return False
EndFunc
Func _Commit()
 If Not $count Then Return False
 If Not _HasPending() Then Return True
 Local $cv=GUICtrlRead($curveIn),$sv=GUICtrlRead($slopeIn),$bg=GUICtrlRead($terrain)
 If Not StringRegExp($cv,'^-?[0-9]+$') Or Not StringRegExp($sv,'^-?[0-9]+$') Or Not StringRegExp($bg,'^[0-9]$') Or Number($cv)<-6 Or Number($cv)>6 Or Number($sv)<-3 Or Number($sv)>3 Then
  MsgBox($MB_ICONERROR,'Valeurs','Courbure : -6 a 6 ; pente : -3 a 3 ; paysage : 0 a 9.')
  Return False
 EndIf
 For $j=0 To 3
  If Not StringRegExp(GUICtrlRead($hazIn[$j]),'^[0-9A-Fa-f]{4}$') Then
   MsgBox($MB_ICONERROR,'Obstacle','Chaque code doit avoir 4 chiffres hexadecimaux.')
   Return False
  EndIf
 Next
 Local $former=_CapturePiece($selected)
 If $curve[$selected]<>Number($cv) Or $slope[$selected]<>Number($sv) Or $savedTerrain<>$bg Then $dirty=True
 If (GUICtrlRead($tunnel)=$GUI_CHECKED)<>$oldTunnel Then $dirty=True
 If (GUICtrlRead($forest)=$GUI_CHECKED)<>$oldForest Then $dirty=True
 $oldForest=(GUICtrlRead($forest)=$GUI_CHECKED)
 $oldTunnel=(GUICtrlRead($tunnel)=$GUI_CHECKED)
 If $lanes[$selected]<>Number(GUICtrlRead($lanesIn)) Then $dirty=True
 $lanes[$selected]=Number(GUICtrlRead($lanesIn))
 $curve[$selected]=Number($cv)
 $slope[$selected]=Number($sv)
 For $j=0 To 3
  Local $v=StringUpper(GUICtrlRead($hazIn[$j]))
  If $hazard[$selected][$j]<>$v Then $dirty=True
  $hazard[$selected][$j]=$v
 Next
 _Remember($selected,$former)
 _Refresh()
 _Timeline()
 Return True
EndFunc
Func _Refresh()
 If $onMap Then Return
 _GUICtrlListView_DeleteAllItems($table)
 For $i=0 To $count-1
  GUICtrlCreateListViewItem($i & '|' & $curve[$i] & '|' & $slope[$i] & '|' & $hazard[$i][0] & '|' & $hazard[$i][1] & '|' & $hazard[$i][2] & '|' & $hazard[$i][3] & '|' & $lanes[$i],$table)
 Next
EndFunc
Func _Timeline()
 If Not $onMap Then
  _BoardName()
  GUICtrlSetState($backBtn,($histPos>0 ? $GUI_ENABLE : $GUI_DISABLE))
  GUICtrlSetState($redoBtn,($histPos<$histN ? $GUI_ENABLE : $GUI_DISABLE))
 EndIf
 If $onMap Then
  _DrawBoard()
  Return
 EndIf
 If $count<1 Then Return
 _GUICtrlListView_SetItemSelected($table,$selected,True,True)
 _GUICtrlListView_EnsureVisible($table,$selected)
 For $i=0 To $count-1
  Local $x=12+Int($i*970/$count),$width=Int(($i+1)*970/$count)-Int($i*970/$count)
  If $timeline[$i]=0 Then $timeline[$i]=GUICtrlCreateLabel('', $x,76,$width,20)
  Local $col=0x777777
  If $curve[$i]<0 Then $col=0x2674D9
  If $curve[$i]>0 Then $col=0xE08B22
  If $i=$selected Then $col=0xEE3333
  GUICtrlSetBkColor($timeline[$i],$col)
 Next
EndFunc
Func _PickHazard($slot)
 Local $course=Number(IniRead($path,'projet','index','-1'))
 If $course<0 Or $course>17 Then Return
 Local $folder=@ScriptDir & '\..\apercus-objets\' & StringFormat('%02d',$course)
 Local $codes=StringSplit(IniRead($folder & '\types.ini','types','codes',''),'|',2)
 If UBound($codes)<1 Or UBound($codes)>11 Then Return
 Local $child=GUICreate('Objets du circuit',920,330,-1,-1,-1,-1,$gui)
 GUICtrlCreateLabel('Choisir un type existant sur ce circuit ; les couleurs peuvent differer en jeu.',12,8,900,20)
 Local $buttons[12],$chosen='00'
 For $i=0 To UBound($codes)
  Local $x=12+Mod($i,6)*150,$y=30+Int($i/6)*105,$code='00'
  If $i>0 Then
   $code=$codes[$i-1]
   GUICtrlCreateLabel("Objet " & $code,$x+15,$y+28,110,20)
  Else
   GUICtrlCreateLabel('Aucun objet',$x+15,$y+28,110,20)
  EndIf
  Local $label=$code
  If $code='82' Then $label='82 Portique'
  If $code='A2' Then $label='A2 Huile'
  If $code='A3' Then $label='A3 Eau'
  $buttons[$i]=GUICtrlCreateButton($label,$x,$y+73,120,26)
 Next
 Local $text=GUICtrlCreateLabel('Type choisi : 00',12,255,170,20),$posLabel=GUICtrlCreateLabel('Position laterale (-128 a 127)',200,255,190,20)
 Local $old=StringUpper(GUICtrlRead($hazIn[$slot])),$pos=Dec(StringRight($old,2))
 If StringRegExp($old,'^[0-9A-F]{4}$') Then
  $chosen=StringLeft($old,2)
  GUICtrlSetData($text,'Type choisi : ' & $chosen)
 EndIf
 If $pos>127 Then $pos-=256
 Local $position=GUICtrlCreateInput(String($pos),395,250,65,24),$ok=GUICtrlCreateButton('Appliquer',480,248,110,28),$cancel=GUICtrlCreateButton('Annuler',600,248,100,28)
 GUISetState(@SW_SHOW,$child)
 While True
  Local $msg=GUIGetMsg(1)
  If $msg[1]<>$child Then ContinueLoop
  If $msg[0]=$GUI_EVENT_CLOSE Or $msg[0]=$cancel Then ExitLoop
  For $i=0 To UBound($codes)
   If $msg[0]=$buttons[$i] Then
    $chosen='00'
    If $i>0 Then $chosen=$codes[$i-1]
    GUICtrlSetData($text,'Type choisi : ' & $chosen)
   EndIf
  Next
  If $msg[0]=$ok Then
   Local $v=GUICtrlRead($position)
   If Not StringRegExp($v,'^-?[0-9]+$') Or Number($v)<-128 Or Number($v)>127 Then
    MsgBox($MB_ICONERROR,'Position','La position doit etre comprise entre -128 et 127.')
    ContinueLoop
   EndIf
   Local $word='0000'
   If $chosen<>'00' Then $word=$chosen & Hex(BitAND(Number($v),255),2)
   GUICtrlSetData($hazIn[$slot],$word)
   ExitLoop
  EndIf
 WEnd
 GUIDelete($child)
EndFunc
Func _Landscapes()
 Local $child=GUICreate('Choix du paysage - silhouettes en couleurs neutres',590,485,-1,-1,-1,-1,$gui)
 GUICtrlCreateLabel('Cliquer sur un numero. Les couleurs definitives dependent de la palette du circuit.',12,10,560,20)
 Local $buttons[10]
 For $i=0 To 9
  Local $y=38+$i*39
  $buttons[$i]=GUICtrlCreateButton(String($i),12,$y,36,32)
  GUICtrlCreateLabel("Paysage " & $i,65,$y+8,200,20)
 Next
 GUISetState(@SW_SHOW,$child)
 While True
  Local $msg=GUIGetMsg(1)
  If $msg[1]<>$child Then ContinueLoop
  If $msg[0]=$GUI_EVENT_CLOSE Then ExitLoop
  Local $done=False
  For $i=0 To 9
   If $msg[0]=$buttons[$i] Then
    If GUICtrlRead($terrain)<>String($i) Then $dirty=True
    GUICtrlSetData($terrain,$i)
    $done=True
    ExitLoop
   EndIf
  Next
  If $done Then ExitLoop
 WEnd
 GUIDelete($child)
EndFunc
Func _Palette()
 Local $child=GUICreate('Couleurs du brouillon - valeurs RVB 12 bits',940,390,-1,-1,-1,-1,$gui)
 GUICtrlCreateLabel('0-2 : decor ; 3-10 : route ; 11-26 : ciel. Valeurs RVB hexadecimales.',15,10,900,20)
 Local $inputs[27],$sample[27]
 For $i=0 To 26
  Local $x=15+Int($i/9)*300,$y=40+Mod($i,9)*30
  GUICtrlCreateLabel('Couleur ' & $i,$x,$y+4,75,20)
  $inputs[$i]=GUICtrlCreateInput($colors[$i],$x+80,$y,60,24)
  $sample[$i]=GUICtrlCreateLabel('', $x+150,$y,45,24)
  Local $r=Dec(StringMid($colors[$i],1,1))*17,$g=Dec(StringMid($colors[$i],2,1))*17,$b=Dec(StringMid($colors[$i],3,1))*17
  GUICtrlSetBkColor($sample[$i],$r*65536+$g*256+$b)
 Next
 Local $ok=GUICtrlCreateButton('Appliquer',15,325,110,28),$cancel=GUICtrlCreateButton('Annuler',135,325,100,28)
 GUISetState(@SW_SHOW,$child)
 While True
  Local $msg=GUIGetMsg(1)
  If $msg[1]<>$child Then ContinueLoop
  If $msg[0]=$GUI_EVENT_CLOSE Or $msg[0]=$cancel Then ExitLoop
  If $msg[0]=$ok Then
   Local $valid=True
   For $i=0 To 26
    If Not StringRegExp(GUICtrlRead($inputs[$i]),'^[0-9A-Fa-f]{3}$') Then $valid=False
   Next
   If Not $valid Then
    MsgBox($MB_ICONERROR,'Couleurs','Chaque couleur doit comporter trois chiffres hexadecimaux.')
    ContinueLoop
   EndIf
   For $i=0 To 26
    Local $value=StringUpper(GUICtrlRead($inputs[$i]))
    If $colors[$i]<>$value Then $dirty=True
    $colors[$i]=$value
   Next
   ExitLoop
  EndIf
 WEnd
 GUIDelete($child)
EndFunc
Func _WriteProject($f)
 If $isClosed And (GUICtrlRead($hedgeButton)=$GUI_CHECKED Or IniRead($f,"circuit_ferme","haies","")<>"") Then
  If Not IniWrite($f,"circuit_ferme","haies",GUICtrlRead($hedgeButton)=$GUI_CHECKED ? "1" : "0") Then Return False
 EndIf
 If Not _WriteStructures($f) Then Return False
 If $oldForest Then
  If Not IniWrite($f,'foret','saint_cloud','1') Then Return False
 ElseIf IniRead($f,'foret','saint_cloud','')<>'' Then
  If Not IniDelete($f,'foret','saint_cloud') Then Return False
 EndIf
 If $oldTunnel Then
  If Not IniWrite($f,'tunnel','saint_cloud','1') Then Return False
 ElseIf IniRead($f,'tunnel','saint_cloud','')<>'' Then
  If Not IniDelete($f,'tunnel','saint_cloud') Then Return False
 EndIf
 If Not IniWrite($f,'projet','paysage',GUICtrlRead($terrain)) Then Return False
 Local $packedColors=''
 For $i=0 To 26
  $packedColors &= $colors[$i]
 Next
 If Not IniWrite($f,'projet','couleurs',$packedColors) Then Return False
 For $i=0 To $count-1
  Local $key='s' & StringFormat('%03d',$i)
  If $lanes[$i]<>4 Then
   If Not IniWrite($f,'voies',$key,$lanes[$i]) Then Return False
  ElseIf IniRead($f,'voies',$key,'')<>'' Then
   If Not IniDelete($f,'voies',$key) Then Return False
  EndIf
  Local $v=$curve[$i] & ',' & $slope[$i]
  For $j=0 To 3
   $v &= ',' & $hazard[$i][$j]
  Next
  $v &= ',' & $flags[$i]
  If Not IniWrite($f,'segments','s' & StringFormat('%03d',$i),$v) Then Return False
 Next
 Return True
EndFunc

#include "sauvegarde-projet.au3"
