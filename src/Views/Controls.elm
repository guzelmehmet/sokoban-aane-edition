module Views.Controls exposing (..)

import Html exposing (..)
import Html.Attributes exposing (alt, class, classList, src)
import Html.Events exposing (on)
import Json.Decode as Decode


undoButtons : { undoMove : msg, undoLevel : msg } -> Html msg
undoButtons { undoMove, undoLevel } =
    div [ class "undo-buttons" ]
        [ keyboardButton [ "undo-move" ] undoMove "Hamleyi Geri Al (M)"
        , keyboardButton [ "undo-level" ] undoLevel "Bölümü Yeniden Başlat (L)"
        ]


arrowKeys : { up : msg, right : msg, down : msg, left : msg } -> msg -> Html msg
arrowKeys { up, right, down, left } release =
    div [ class "arrow-buttons" ]
        [ portraitButton [ "arrow-button", "arrow-up" ] up release "Yusuf" "/portraits/yusuf.jpg"
        , portraitButton [ "arrow-button", "arrow-left" ] left release "Mustafa" "/portraits/mustafa.jpg"
        , portraitButton [ "arrow-button", "arrow-down" ] down release "Reyhan" "/portraits/reyhan.jpg"
        , portraitButton [ "arrow-button", "arrow-right" ] right release "Elif" "/portraits/elif.jpg"
        ]


keyboardButton : List String -> msg -> String -> Html msg
keyboardButton classes msg label =
    let
        defaultClasses =
            [ ( "keyboard-button", True ) ]

        customClasses =
            List.map (\className -> ( className, True )) classes
    in
    button
        [ classList (List.append defaultClasses customClasses)
        , on "click" (Decode.succeed msg)
        ]
        [ text label ]


portraitButton : List String -> msg -> msg -> String -> String -> Html msg
portraitButton classes press release name imagePath =
    button
        [ classList
            (List.append
                [ ( "keyboard-button", True ) ]
                (List.map (\className -> ( className, True )) classes)
            )
        , on "pointerdown" (Decode.succeed press)
        , on "pointerup" (Decode.succeed release)
        , on "pointercancel" (Decode.succeed release)
        , on "pointerleave" (Decode.succeed release)
        ]
        [ img [ src imagePath, alt name, class "arrow-portrait" ] [] ]
