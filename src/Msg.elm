module Msg exposing (..)

import Data.Movement exposing (Direction)
import Json.Decode as Decode


type Msg
    = Move Direction
    | ArrowPressed Direction
    | ArrowReleased
    | HoldTick
    | SwipeStart Float Float
    | SwipeEnd Float Float
    | SwipeCancel
    | SetSwipeEnabled Bool
    | UndoMove
    | UndoLevel
    | RequestStartOverConfirmation
    | ConfirmStartOver
    | CancelStartOver
    | AdvanceLevel
    | ShowLevelSelect
    | SelectLevel Int
    | ExportProgress
    | RequestImportProgress
    | ImportProgress Decode.Value
    | NoOp
