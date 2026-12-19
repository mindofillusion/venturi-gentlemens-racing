#include-once
Global $structureRows = ""

Func _LoadStructures($file)
 $structureRows = ""
 Local $rows = IniReadSection($file,"ouvrages")
 If Not IsArray($rows) Then Return
 For $i = 1 To $rows[0][0]
  If $structureRows <> "" Then $structureRows &= @LF
  $structureRows &= $rows[$i][1]
 Next
EndFunc

Func _WriteStructures($file)
 If IsArray(IniReadSection($file,"ouvrages")) Then
  If Not IniDelete($file,"ouvrages") Then Return False
 EndIf
 If $structureRows = "" Then Return True
 Local $rows = StringSplit($structureRows,@LF,2)
 For $i = 0 To UBound($rows)-1
  If Not IniWrite($file,"ouvrages","o" & StringFormat("%03d",$i),$rows[$i]) Then Return False
 Next
 Return True
EndFunc

Func _Structures()
 Local $prior=_WorkState()
 Local $draft=$structureRows
 If $oldTunnel Then
  If $draft<>"" Then $draft &= @LF
  $draft &= "tunnel|628|738|SAINT-CLOUD"
 EndIf
 If $oldForest Then
  If $draft<>"" Then $draft &= @LF
  $draft &= "bois|936|1013|"
 EndIf
 Local $child=GUICreate("Ouvrages du circuit",615,447,-1,-1,-1,-1,$gui)
 Local $list=GUICtrlCreateListView("Ouvrage|Entrée|Sortie|Panneau|Style|Pylônes|Milieu|Hauteur",12,12,590,165)
 For $i=0 To 7
  _GUICtrlListView_SetColumnWidth($list,$i,73)
 Next
 GUICtrlCreateLabel("Type",12,189,90,18)
 GUICtrlCreateLabel("Entrée",135,189,70,18)
 GUICtrlCreateLabel("Sortie",223,189,70,18)
 GUICtrlCreateLabel("Panneau facultatif",324,189,200,18)
 Local $kind=GUICtrlCreateCombo("",12,208,112,25,3),$begin=GUICtrlCreateInput($selected*16,135,208,74,25),$finish=GUICtrlCreateInput(MinimumPosition($selected*16+48),223,208,75,25)
 Local $sign=GUICtrlCreateInput("",324,208,230,25)
 GUICtrlSetData($kind,"pont|tunnel|bois","pont")
 GUICtrlCreateLabel("Positions de 0 à " & ($count*16-1) & ". Chaque segment contient 16 positions.",12,246,550,20)
 GUICtrlCreateLabel("Structure",12,275,95,20)
 GUICtrlCreateLabel("Pylônes",149,275,85,20)
 GUICtrlCreateLabel("Milieu",245,275,115,20)
 GUICtrlCreateLabel("Hauteur indicative (m)",390,275,185,20)
 Local $style=GUICtrlCreateCombo("",12,297,120,23,3),$pylons=GUICtrlCreateInput("2",149,297,68,24)
 Local $milieu=GUICtrlCreateCombo("",245,297,118,23,3),$height=GUICtrlCreateInput("0",390,297,83,24)
 GUICtrlSetData($style,"arches|haubans","arches")
 GUICtrlSetData($milieu,"eau|vallee","eau")
 Local $add=GUICtrlCreateButton("Ajouter",12,348,90,27),$change=GUICtrlCreateButton("Modifier",114,348,90,27),$remove=GUICtrlCreateButton("Supprimer",216,348,96,27)
 Local $ok=GUICtrlCreateButton("Valider",398,398,90,27),$cancel=GUICtrlCreateButton("Annuler",498,398,90,27),$rows,$sel=-1,$refresh=True
 GUISetState(@SW_SHOW,$child)
 While True
  If $refresh Then
   _GUICtrlListView_DeleteAllItems($list)
   If $draft<>"" Then
    $rows=StringSplit($draft,@LF,2)
    For $row In $rows
     GUICtrlCreateListViewItem($row,$list)
    Next
   EndIf
   If $sel=-1 And $draft<>"" Then
    For $idx=0 To UBound($rows)-1
     Local $part=StringSplit($rows[$idx],"|",2)
     If UBound($part)<3 Then ContinueLoop
     If $selected*16+15>=Number($part[1]) And $selected*16<=Number($part[2]) Then
      _GUICtrlListView_SetItemSelected($list,$idx,True,True)
      _GUICtrlListView_EnsureVisible($list,$idx)
      ExitLoop
     EndIf
    Next
   EndIf
   $sel=-1
   $refresh=False
  EndIf
  Local $msg=GUIGetMsg(1)
  If $msg[1]<>$child Then ContinueLoop
  If $msg[0]=$GUI_EVENT_CLOSE Or $msg[0]=$cancel Then ExitLoop
  Local $current=_GUICtrlListView_GetNextItem($list)
  If $current<>$sel And $current>=0 And IsArray($rows) Then
   Local $v=StringSplit($rows[$current],"|",2)
   If UBound($v)=4 Or UBound($v)=8 Then
    _GUICtrlComboBox_SelectString($kind,$v[0])
    GUICtrlSetData($begin,$v[1])
    GUICtrlSetData($finish,$v[2])
    GUICtrlSetData($sign,$v[3])
    _GUICtrlComboBox_SelectString($style,"arches")
    _GUICtrlComboBox_SelectString($milieu,"eau")
    GUICtrlSetData($pylons,"2")
    GUICtrlSetData($height,"0")
    If UBound($v)=8 Then
     _GUICtrlComboBox_SelectString($style,$v[4])
     GUICtrlSetData($pylons,$v[5])
     _GUICtrlComboBox_SelectString($milieu,$v[6])
     GUICtrlSetData($height,$v[7])
    EndIf
   EndIf
   $sel=$current
  EndIf
  If $msg[0]=$ok Then
   Local $problem=_CheckWorkList($draft)
   If $problem<>"" Then
    MsgBox($MB_ICONERROR,"Ouvrages",$problem,0,$child)
    ContinueLoop
   EndIf
   If $draft<>$structureRows Or $oldForest Or $oldTunnel Then
    $dirty=True
    $structureRows=$draft
    $oldForest=False
    $oldTunnel=False
    GUICtrlSetState($forest,$GUI_UNCHECKED)
    GUICtrlSetState($tunnel,$GUI_UNCHECKED)
    _RecordChange(-1,$prior,_WorkState())
   EndIf
   ExitLoop
  EndIf
  If $msg[0]<>$add And $msg[0]<>$change And $msg[0]<>$remove Then ContinueLoop
  If $msg[0]<>$add And $current<0 Then ContinueLoop
  Local $newValue=StringLower(GUICtrlRead($kind)) & "|" & GUICtrlRead($begin) & "|" & GUICtrlRead($finish) & "|" & StringUpper(StringStripWS(GUICtrlRead($sign),3))
  If GUICtrlRead($kind)="pont" And $msg[0]<>$remove Then
   If Not StringRegExp(GUICtrlRead($pylons),"^[1-9][0-9]*$") Or Not StringRegExp(GUICtrlRead($height),"^[0-9]+$") Then
    MsgBox($MB_ICONERROR,"Pont","Vérifier le nombre de pylônes et la hauteur.",0,$child)
    ContinueLoop
   EndIf
   $newValue &= "|" & GUICtrlRead($style) & "|" & GUICtrlRead($pylons) & "|" & GUICtrlRead($milieu) & "|" & GUICtrlRead($height)
  EndIf
  If $msg[0]<>$remove Then
   If Not StringRegExp(GUICtrlRead($begin),'^\d+$') Or Not StringRegExp(GUICtrlRead($finish),'^\d+$') Or Number(GUICtrlRead($begin))>=Number(GUICtrlRead($finish)) Or Number(GUICtrlRead($finish))>=$count*16 Or StringLen(GUICtrlRead($sign))>20 Or StringInStr(GUICtrlRead($sign),"|") Then
    MsgBox($MB_ICONERROR,"Ouvrages","Vérifier les deux positions et le libellé du panneau.",0,$child)
    ContinueLoop
   EndIf
  EndIf
  If $msg[0]=$add Then
   If $draft<>"" Then $draft &= @LF
   $draft &= $newValue
  Else
   $draft=""
   For $i=0 To UBound($rows)-1
    If $i=$current And $msg[0]=$remove Then ContinueLoop
    If $draft<>"" Then $draft &= @LF
    If $i=$current Then
     $draft &= $newValue
    Else
     $draft &= $rows[$i]
    EndIf
   Next
  EndIf
  $refresh=True
 WEnd
 GUIDelete($child)
 GUISwitch($gui)
EndFunc

Func MinimumPosition($pos)
 If $pos>=$count*16 Then Return $count*16-1
 Return $pos
EndFunc