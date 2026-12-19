#include-once
Global $fondBearing=0,$fondBtn,$fondImg=0,$fondFile="",$fondX=0,$fondY=0,$fondScale=1,$fondRot=0,$fondOpacity=75
Func _DropFond()
 If $fondImg Then _GDIPlus_ImageDispose($fondImg)
 $fondImg=0
 $fondBearing=0
 $fondFile=""
 GUICtrlSetData($fondBtn,"Plan de fond…")
EndFunc
Func _RenderFond()
 If Not $fondImg Or Not $fondOpacity Then Return
 Local $w=_GDIPlus_ImageGetWidth($fondImg),$h=_GDIPlus_ImageGetHeight($fondImg)
 Local $ratio=$fondScale*$mapScale
 _GDIPlus_GraphicsTranslateTransform($mapG,$px[0]+$fondX*$mapScale,$pyMap[0]+$fondY*$mapScale)
 _GDIPlus_GraphicsRotateTransform($mapG,$fondRot)
 _GDIPlus_GraphicsDrawImageRect($mapG,$fondImg,0,0,$w*$ratio,$h*$ratio)
 _GDIPlus_GraphicsResetTransform($mapG)
 _GDIPlus_BrushSetSolidColor($mapBrush,BitOR(BitShift(Int((100-$fondOpacity)*2.55),-24),0x78AB78))
 _GDIPlus_GraphicsFillRect($mapG,0,38,768,380,$mapBrush)
EndFunc
Func _FitFond()
 $zoomed=False
 _LayoutMap()
 Local $w=_GDIPlus_ImageGetWidth($fondImg),$h=_GDIPlus_ImageGetHeight($fondImg)
 $fondScale=725/$w
 If $fondScale*$h>350 Then $fondScale=350/$h
 $fondScale/=$mapScale
 $fondX=(384-$px[0])/$mapScale-$w*$fondScale/2
 $fondY=(226-$pyMap[0])/$mapScale-$h*$fondScale/2
 $fondRot=0
 $fondOpacity=75
EndFunc
Func _SetFond($f)
 Local $img=_GDIPlus_ImageLoadFromFile($f)
 If Not $img Then Return False
 If _GDIPlus_ImageGetWidth($img)*_GDIPlus_ImageGetHeight($img)>24000000 Then
  _GDIPlus_ImageDispose($img)
  Return False
 EndIf
 _DropFond()
 $fondFile=$f
 $fondImg=$img
 _FitFond()
 GUICtrlSetData($fondBtn,"Régler le plan…")
 _DrawBoard()
 Return True
EndFunc
Func _CurveList()
 Local $s=""
 For $i=0 To $count-1
  If $i Then $s&=","
  $s&=$curve[$i]
 Next
 Return $s
EndFunc
Func _UseCurves($s)
 Local $v=StringSplit($s,",",2)
 If UBound($v)<>$count Then Return False
 For $i=0 To $count-1
  If Not StringRegExp($v[$i],"^-?[0-6]$") Then Return False
 Next
 For $i=0 To $count-1
  $curve[$i]=Number($v[$i])
 Next
 Return True
EndFunc
Func _SuggestFond($reverse,$test=False)
 Local $tmp=@TempDir & "\vgr-" & @AutoItPID & "-" & Random(10000,99999,1) & ".ini"
 Local $python=@LocalAppDataDir & "\Python\bin\python.exe"
 If Not FileExists($python) Then $python="py.exe"
 Local $cmd='"' & $python & '" "' & @ScriptDir & '\plan_trace.py" "' & $fondFile & '" ' & $count & ' "' & $tmp & '" ' & Int($reverse)
 Local $ret=RunWait($cmd,@ScriptDir,@SW_HIDE)
 If @error Or $ret<>0 Or Not FileExists($tmp) Then
  FileDelete($tmp)
  If Not $test Then
   Local $why="Utilisez une seule boucle fermée, contrastée, sans croisements ni légendes et un projet de 24 à 256 segments."
   If $ret<>2 Then $why="L’analyse nécessite Python 3, Pillow et NumPy sur ce PC. Le calage manuel reste disponible."
   MsgBox(48,"Aucune proposition",$why)
  EndIf
  Return False
 EndIf
 Local $before=_CurveList(),$next=IniRead($tmp,"plan","courbes","")
 Local $x=$fondX,$y=$fondY,$sc=$fondScale,$ang=$fondRot,$z=$zoomed,$op=$fondOpacity,$check=GUICtrlRead($loopView),$bearing=$fondBearing
 If Not _UseCurves($next) Then
  FileDelete($tmp)
  Return False
 EndIf
 $fondX=Number(IniRead($tmp,"plan","x","0"))
 $fondY=Number(IniRead($tmp,"plan","y","0"))
 $fondScale=Number(IniRead($tmp,"plan","zoom","1"))
 $fondRot=Number(IniRead($tmp,"plan","angle","0"))
 ; Keep the imported map north-up. Apply the inverse rotation to the track.
 $fondBearing=-$fondRot*0.01745329252
 Local $origin=$fondX
 $fondX=$origin*Cos($fondBearing)-$fondY*Sin($fondBearing)
 $fondY=$origin*Sin($fondBearing)+$fondY*Cos($fondBearing)
 $fondRot=0
 Local $gap=Round(Number(IniRead($tmp,"plan","fermeture","0")),2)
 Local $err=Round(Number(IniRead($tmp,"plan","ecart","0")),2)
 FileDelete($tmp)
 $zoomed=False
 $fondOpacity=80
 GUICtrlSetState($loopView,$GUI_CHECKED)
 _DrawBoard()
 Local $ok=True
 If Not $test Then $ok=(MsgBox(36,"Proposition de tracé","Conserver les " & $count & " courbes proposées ? Les autres données resteront en place." & @CRLF & "Écart maximal sur la carte bouclée : " & $err & " segment(s)." & @CRLF & "Écart de fermeture brut : " & $gap & " segment(s). Vérifiez départ, ouvrages et relief avant export.")=6)
 If $ok Then
  _RecordChange(-3,$before,$next)
  $stamping=False
 Else
  _UseCurves($before)
  $fondBearing=$bearing
  $fondX=$x
  $fondY=$y
  $fondScale=$sc
  $fondRot=$ang
  $zoomed=$z
  $fondOpacity=$op
  GUICtrlSetState($loopView,$check)
 EndIf
 _SelectPiece($selected)
 Return $ok
EndFunc
Func _ChangeFond($zoom,$degrees)
 If $fondScale*$zoom<0.00001 Or $fondScale*$zoom>32 Then Return
 Local $dx=(384-$px[0])/$mapScale,$dy=(226-$pyMap[0])/$mapScale
 Local $u=($fondX-$dx)*$zoom,$v=($fondY-$dy)*$zoom,$a=$degrees*0.01745329252
 $fondX=$dx+$u*Cos($a)-$v*Sin($a)
 $fondY=$dy+$v*Cos($a)+$u*Sin($a)
 $fondScale*=$zoom
 $fondRot+=$degrees
EndFunc
Func _PickFond()
 Local $file=FileOpenDialog("Plan de fond",@MyDocumentsDir,"Images (*.png;*.jpg;*.jpeg;*.bmp)",1)
 If @error Then Return False
 If _SetFond($file) Then Return True
 MsgBox(48,"Plan de fond","Image illisible ou supérieure à 24 mégapixels.")
 Return False
EndFunc
Func _PanelFond()
 If Not $count Then Return
 If Not _Commit() Then Return
 If Not $fondImg Then
  If Not _PickFond() Then Return
 EndIf
 Local $pos=WinGetPos($gui)
 Local $d=GUICreate("Plan de fond",306,443,$pos[0]+790,$pos[1]+75,-1,-1,$gui)
 GUISetFont(9,400,0,"Segoe UI",$d)
 Local $load=GUICtrlCreateButton("Changer…",12,12,89,29),$fit=GUICtrlCreateButton("Recentrer",106,12,90,29),$clear=GUICtrlCreateButton("Retirer",201,12,93,29)
 GUICtrlCreateLabel("Opacité",12,55,80,22)
 Local $opacity=GUICtrlCreateSlider(76,49,222,34)
 GUICtrlSetLimit($opacity,100,0)
 GUICtrlSetData($opacity,$fondOpacity)
 Local $l=GUICtrlCreateButton("←",10,116,43,32),$r=GUICtrlCreateButton("→",104,116,43,32),$up=GUICtrlCreateButton("↑",57,83,43,32),$down=GUICtrlCreateButton("↓",57,148,43,32)
 Local $minus=GUICtrlCreateButton("Zoom −",158,90,65,32),$plus=GUICtrlCreateButton("Zoom +",228,90,65,32),$ccw=GUICtrlCreateButton("↶",158,130,65,32),$cw=GUICtrlCreateButton("↷",228,130,65,32)
 Local $fine=GUICtrlCreateCheckbox("Réglage fin",158,169,135,24)
 GUICtrlCreateLabel("Dessin automatique",12,210,270,24)
 GUICtrlSetFont(-1,11,600)
 GUICtrlCreateLabel("Un trait contrasté formant une seule boucle, sans croisement. Seules les courbes changent.",12,239,282,45)
 Local $inverse=GUICtrlCreateCheckbox("Sens antihoraire",12,284,273,23)
 Local $apply=GUICtrlCreateButton("Proposer un tracé…",12,311,282,32)
 GUICtrlCreateLabel("Le plan reste dans la session de travail. Seul le tracé sera enregistré dans le fichier VTC.",12,353,285,40)
 Local $done=GUICtrlCreateButton("Terminer",12,399,282,32)
 GUISetState(@SW_DISABLE,$gui)
 GUISetState(@SW_SHOW,$d)
 While 1
  Local $ev=GUIGetMsg(1)
  If $ev[1]<>$d Or Not $ev[0] Then ContinueLoop
  Local $prec=(GUICtrlRead($fine)=$GUI_CHECKED),$step=($prec ? 1 : 10)/$mapScale
  Local $za=($prec ? 1.01 : 1.1),$da=($prec ? 1 : 10)
  Switch $ev[0]
   Case $done,$GUI_EVENT_CLOSE
    ExitLoop
   Case $load
    If _PickFond() Then GUICtrlSetData($opacity,$fondOpacity)
   Case $clear
    _DropFond()
    ExitLoop
   Case $fit
    _FitFond()
    GUICtrlSetData($opacity,$fondOpacity)
   Case $opacity
    $fondOpacity=GUICtrlRead($opacity)
   Case $l
    $fondX-=$step
   Case $r
    $fondX+=$step
   Case $up
    $fondY-=$step
   Case $down
    $fondY+=$step
   Case $minus
    _ChangeFond(1/$za,0)
   Case $plus
    _ChangeFond($za,0)
   Case $ccw
    _ChangeFond(1,-$da)
   Case $cw
    _ChangeFond(1,$da)
   Case $apply
    _SuggestFond(GUICtrlRead($inverse)=$GUI_CHECKED)
    GUICtrlSetData($opacity,$fondOpacity)
   Case Else
    ContinueLoop
  EndSwitch
  _DrawBoard()
 WEnd
 GUISetState(@SW_ENABLE,$gui)
 GUIDelete($d)
 GUISwitch($gui)
 _DrawBoard()
EndFunc
