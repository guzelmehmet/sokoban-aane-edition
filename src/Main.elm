port module Main exposing (Flags, Model, clearProgress, endOfLevelKeyDecoder, getErrorMessage, inGameKeyDecoder, init, initialModel, keyToMsg, main, saveProgress, subscriptions, update, view)

import Browser as Browser
import Browser.Events as Events
import Data.Game as Game exposing (Game)
import Data.Level as Level exposing (Level)
import Data.LevelTemplate exposing (..)
import Data.Movement exposing (Direction(..), MoveError(..))
import Data.Progress exposing (Progress)
import Html exposing (..)
import Html.Attributes exposing (checked, disabled, style, type_)
import Html.Events exposing (onCheck, onClick)
import Json.Decode as Decode
import Msg exposing (..)
import Time
import Views.Controls
import Views.GameInfo
import Views.Header
import Views.Level
import Views.Popups


main : Program Flags Model Msg
main =
    Browser.element
        { init = init
        , view = view
        , update = update
        , subscriptions = subscriptions
        }


type alias Flags =
    { progress : Maybe Progress
    , swipeEnabled : Bool
    }


type alias Model =
    { game : Game
    , message : Maybe String
    , isStartingOver : Bool
    , completedLevels : List Int
    , unlockedLevel : Int
    , showLevelSelect : Bool
    , returnToSelect : Bool
    , swipeEnabled : Bool
    , swipeStart : Maybe ( Float, Float )
    , heldDirection : Maybe Direction
    , holdTicks : Int
    }


initialModel : Flags -> Model
initialModel flags =
    let
        game =
            flags.progress
                |> Maybe.map Game.fromProgress
                |> Maybe.withDefault Game.new

        message =
            Game.currentLevel game
                |> Maybe.map Level.number
                |> Maybe.map (\n -> "Bölüm yükleniyor: " ++ String.fromInt n ++ "...")

        completed =
            flags.progress
                |> Maybe.map .completedLevels
                |> Maybe.withDefault []

        unlocked =
            flags.progress
                |> Maybe.map .unlockedLevel
                |> Maybe.withDefault 0
    in
    { game = game
    , message = message
    , isStartingOver = False
    , completedLevels = completed
    , unlockedLevel = unlocked
    , showLevelSelect = False
    , returnToSelect = False
    , swipeEnabled = flags.swipeEnabled
    , swipeStart = Nothing
    , heldDirection = Nothing
    , holdTicks = 0
    }


init : Flags -> ( Model, Cmd Msg )
init flags =
    ( initialModel flags, Cmd.none )


port saveProgress : Progress -> Cmd msg


port clearProgress : () -> Cmd msg


port setSwipeEnabled : Bool -> Cmd msg

port exportProgress : Progress -> Cmd msg

port requestImportProgress : () -> Cmd msg

port importProgress : (Decode.Value -> msg) -> Sub msg


progressDecoder : Decode.Decoder Progress
progressDecoder =
    Decode.map5
        (\level moves pushes completed unlocked ->
            { levelNumber = level
            , totalMoves = moves
            , totalPushes = pushes
            , completedLevels = completed
            , unlockedLevel = unlocked
            }
        )
        (Decode.field "levelNumber" Decode.int)
        (Decode.field "totalMoves" Decode.int)
        (Decode.field "totalPushes" Decode.int)
        (Decode.field "completedLevels" (Decode.list Decode.int))
        (Decode.field "unlockedLevel" Decode.int)


getErrorMessage : MoveError -> String
getErrorMessage err =
    case err of
        Impossible ->
            "Beklenmeyen bir hata oluştu."

        BlockedByCrate ->
            "Olmadı... Tekrar dene."

        BlockedByBlock ->
            "Çarpışma!"


makeProgress : Game -> List Int -> Int -> Progress
makeProgress game completed unlocked =
    { levelNumber = min 50 unlocked
    , totalMoves = Game.getTotalMoves game
    , totalPushes = Game.getTotalPushes game
    , completedLevels = completed
    , unlockedLevel = unlocked
    }


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        ArrowPressed direction ->
            let
                ( movedModel, cmd ) =
                    update (Move direction) model
            in
            ( { movedModel | heldDirection = Just direction, holdTicks = 0 }
            , cmd
            )

        ArrowReleased ->
            ( { model | heldDirection = Nothing, holdTicks = 0 }, Cmd.none )

        HoldTick ->
            case model.heldDirection of
                Nothing ->
                    ( model, Cmd.none )

                Just direction ->
                    if model.holdTicks < 3 then
                        ( { model | holdTicks = model.holdTicks + 1 }, Cmd.none )
                    else
                        update (Move direction) model

        Move direction ->
            case Game.move direction model.game of
                Result.Err err ->
                    ( { model | message = Just (getErrorMessage err) }, Cmd.none )

                Result.Ok game ->
                    let
                        won =
                            Game.levelWon game

                        currentNumber =
                            Game.currentLevel game
                                |> Maybe.map Level.number
                                |> Maybe.withDefault 0

                        completed =
                            if won && not (List.member currentNumber model.completedLevels) then
                                model.completedLevels ++ [ currentNumber ]

                            else
                                model.completedLevels

                        unlocked =
                            if won then
                                min 50 (max model.unlockedLevel (currentNumber + 1))

                            else
                                model.unlockedLevel

                        cmd =
                            if won then
                                saveProgress (makeProgress game completed unlocked)

                            else
                                Cmd.none
                    in
                    ( { model
                        | game = game
                        , message = Nothing
                        , completedLevels = completed
                        , unlockedLevel = unlocked
                      }
                    , cmd
                    )

        SwipeStart x y ->
            if model.swipeEnabled then
                ( { model | swipeStart = Just ( x, y ) }, Cmd.none )
            else
                ( model, Cmd.none )

        SwipeEnd x y ->
            case model.swipeStart of
                Nothing ->
                    ( model, Cmd.none )

                Just ( startX, startY ) ->
                    let
                        dx = x - startX
                        dy = y - startY
                        distanceX = abs dx
                        distanceY = abs dy
                        clearedModel = { model | swipeStart = Nothing }
                    in
                    if max distanceX distanceY < 25 then
                        ( clearedModel, Cmd.none )
                    else if distanceX > distanceY then
                        update (Move (if dx > 0 then Right else Left)) clearedModel
                    else
                        update (Move (if dy > 0 then Down else Up)) clearedModel

        SwipeCancel ->
            ( { model | swipeStart = Nothing }, Cmd.none )

        SetSwipeEnabled enabled ->
            ( { model | swipeEnabled = enabled, swipeStart = Nothing }
            , setSwipeEnabled enabled
            )

        UndoMove ->
            ( { model | game = Game.undoMove model.game, message = Just "Son anda kurtardın!" }, Cmd.none )

        UndoLevel ->
            ( { model | game = Game.undoLevel model.game, message = Just "Bu bölüm kolay değilmiş!" }, Cmd.none )

        AdvanceLevel ->
            if model.returnToSelect then
                ( { model | showLevelSelect = True, returnToSelect = False }, Cmd.none )

            else
                let
                    newGame =
                        Game.advanceLevel model.game

                    newMessage =
                        Game.currentLevel newGame
                            |> Maybe.map Level.number
                            |> Maybe.map (\n -> "Bölüm yükleniyor: " ++ String.fromInt n ++ "...")

                    cmd =
                        saveProgress (makeProgress newGame model.completedLevels model.unlockedLevel)
                in
                ( { model | game = newGame, message = newMessage }, cmd )

        ShowLevelSelect ->
            ( { model | showLevelSelect = True }, Cmd.none )

        SelectLevel number ->
            if number > model.unlockedLevel then
                ( model, Cmd.none )

            else
                let
                    progress =
                        makeProgress model.game model.completedLevels model.unlockedLevel

                    selectedProgress =
                        { progress | levelNumber = number }

                    newGame =
                        Game.fromProgress selectedProgress

                    newMessage =
                        Just ("Bölüm yükleniyor: " ++ String.fromInt number ++ "...")

                in
                ( { model
                    | game = newGame
                    , message = newMessage
                    , showLevelSelect = False
                    , returnToSelect = number < model.unlockedLevel
                  }
                , Cmd.none
                )

        RequestStartOverConfirmation ->
            ( { model | isStartingOver = True }, Cmd.none )

        CancelStartOver ->
            ( { model | isStartingOver = False }, Cmd.none )

        ConfirmStartOver ->
            ( initialModel { progress = Nothing, swipeEnabled = model.swipeEnabled }, clearProgress () )

        ExportProgress ->
            ( model, exportProgress (makeProgress model.game model.completedLevels model.unlockedLevel) )

        RequestImportProgress ->
            ( model, requestImportProgress () )

        ImportProgress value ->
            case Decode.decodeValue progressDecoder value of
                Err _ ->
                    ( { model | message = Just "Geçersiz yedek dosyası." }, Cmd.none )

                Ok progress ->
                    if
                        progress.levelNumber < 0
                            || progress.levelNumber > 50
                            || progress.unlockedLevel < 0
                            || progress.unlockedLevel > 50
                            || progress.totalMoves < 0
                            || progress.totalPushes < 0
                            || not (List.all (\n -> n >= 0 && n <= 50) progress.completedLevels)
                    then
                        ( { model | message = Just "Yedek verisi geçersiz." }, Cmd.none )

                    else
                        ( { model
                            | game = Game.fromProgress progress
                            , completedLevels = progress.completedLevels
                            , unlockedLevel = progress.unlockedLevel
                            , showLevelSelect = True
                            , returnToSelect = False
                            , message = Nothing
                          }
                        , saveProgress progress
                        )

        NoOp ->
            ( model, Cmd.none )


view : Model -> Html Msg
view model =
    if model.showLevelSelect then
        levelSelectView model

    else
        gameView model


levelSelectView : Model -> Html Msg
levelSelectView model =
    div []
        [ Views.Header.renderHeader "Bölüm Seç"
        , div
            [ style "margin" "12px auto"
            , style "max-width" "340px"
            , style "display" "grid"
            , style "grid-template-columns" "repeat(5, 1fr)"
            , style "gap" "7px"
            ]
            (List.map (levelButton model) (List.range 0 50))
        , div
            [ style "display" "flex"
            , style "justify-content" "center"
            , style "gap" "10px"
            , style "margin" "18px auto"
            ]
            [ button [ onClick ExportProgress ] [ text "İlerlemeyi Yedekle" ]
            , button [ onClick RequestImportProgress ] [ text "Yedeği Geri Yükle" ]
            ]
        ]


levelButton : Model -> Int -> Html Msg
levelButton model number =
    let
        isLocked =
            number > model.unlockedLevel

        isCompleted =
            List.member number model.completedLevels

        label =
            if isCompleted then
                "✓ " ++ String.fromInt number

            else
                String.fromInt number

        background =
            if isLocked then
                "#999"

            else if isCompleted then
                "#16803c"

            else
                "#fff"
    in
    button
        [ onClick (SelectLevel number)
        , disabled isLocked
        , style "min-height" "42px"
        , style "border" "2px solid #222"
        , style "background" background
        , style "color" (if isLocked then "#555" else "#000")
        , style "font-family" "inherit"
        , style "font-weight" "bold"
        , style "font-size" "14px"
        ]
        [ text label ]


gameView : Model -> Html Msg
gameView model =
    let
        level =
            Game.currentLevel model.game

        headerButton =
            button
                [ onClick ShowLevelSelect
                , style "display" "block"
                , style "margin" "8px auto"
                , style "padding" "5px 12px"
                ]
                [ text "Bölüm Seç" ]
    in
    case level of
        Just lvl ->
            div []
                [ Views.Header.renderHeader ("Level " ++ String.fromInt (Level.number lvl))
                , headerButton
                , label
                    [ style "display" "block"
                    , style "text-align" "center"
                    , style "margin" "8px auto"
                    ]
                    [ input
                        [ type_ "checkbox"
                        , checked model.swipeEnabled
                        , onCheck SetSwipeEnabled
                        ]
                        []
                    , text " Kaydırarak hareket et"
                    ]
                , div [ style "position" "relative" ]
                    [ Html.map
                        (\b ->
                            if b then
                                ConfirmStartOver

                            else
                                CancelStartOver
                        )
                        (Views.Popups.confirm model.isStartingOver "Baştan başlamak istediğine emin misin? Tüm ilerlemen silinecek.")
                    , Html.map (\_ -> AdvanceLevel)
                        (Views.Popups.endOfLevel
                            (Game.levelWon model.game)
                            ("Bölümü tamamladın: "
                                ++ String.fromInt (Level.number lvl)
                                ++ "\nwith "
                                ++ String.fromInt (Level.moves lvl)
                                ++ " hamle ve \n"
                                ++ String.fromInt (Level.pushes lvl)
                                ++ " itme"
                            )
                        )
                    , Views.Level.renderLevel model.swipeEnabled SwipeStart SwipeEnd SwipeCancel lvl
                    , Views.GameInfo.renderGameInfo
                        { moves = Level.moves lvl
                        , pushes = Level.pushes lvl
                        , message = model.message
                        }
                    , Views.Controls.undoButtons { undoMove = UndoMove, undoLevel = UndoLevel }
                    , Views.Controls.arrowKeys { up = ArrowPressed Up, right = ArrowPressed Right, down = ArrowPressed Down, left = ArrowPressed Left } ArrowReleased
                    ]
                ]

        Nothing ->
            div []
                [ Views.Header.renderHeader "Oyun Bitti"
                , headerButton
                , div [ style "position" "relative" ]
                    [ Html.map
                        (\b ->
                            if b then
                                ConfirmStartOver

                            else
                                CancelStartOver
                        )
                        (Views.Popups.confirm model.isStartingOver "Baştan başlamak istediğine emin misin? Tüm ilerlemen silinecek.")
                    , Views.Level.renderLevel False SwipeStart SwipeEnd SwipeCancel (Level.fromTemplate gameOver)
                    , Views.GameInfo.renderGameOverInfo
                        { moves = Game.getTotalMoves model.game
                        , pushes = Game.getTotalPushes model.game
                        , message = Just "Tebrikler!"
                        }
                    ]
                ]


inGameKeyDecoder : Decode.Decoder Msg
inGameKeyDecoder =
    Decode.map keyToMsg (Decode.field "key" Decode.string)


endOfLevelKeyDecoder : Decode.Decoder Msg
endOfLevelKeyDecoder =
    Decode.map
        (\key ->
            case key of
                "Enter" ->
                    AdvanceLevel

                _ ->
                    NoOp
        )
        (Decode.field "key" Decode.string)


keyToMsg : String -> Msg
keyToMsg key =
    case key of
        "ArrowLeft" ->
            Move Left

        "ArrowRight" ->
            Move Right

        "ArrowUp" ->
            Move Up

        "ArrowDown" ->
            Move Down

        "L" ->
            UndoLevel

        "l" ->
            UndoLevel

        "M" ->
            UndoMove

        "m" ->
            UndoMove

        _ ->
            NoOp


subscriptions : Model -> Sub Msg
subscriptions model =
    let
        keySubscription =
            if model.showLevelSelect then
                Sub.none

            else if Game.isPlaying model.game then
                Events.onKeyDown inGameKeyDecoder

            else if Game.levelWon model.game then
                Events.onKeyDown endOfLevelKeyDecoder

            else
                Sub.none
    in
    Sub.batch
        [ keySubscription
        , importProgress ImportProgress
        , case model.heldDirection of
            Just _ ->
                if Game.isPlaying model.game && not model.showLevelSelect then
                    Time.every 120 (\_ -> HoldTick)
                else
                    Sub.none

            Nothing ->
                Sub.none
        ]
