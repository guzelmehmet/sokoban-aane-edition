module Views.Controls exposing (..)

import Html exposing (..)
import Html.Attributes exposing (alt, class, classList)
import Html.Events exposing (on)
import Json.Decode as Decode


undoButtons : { undoMove : msg, undoLevel : msg } -> Html msg
undoButtons { undoMove, undoLevel } =
    div [ class "undo-buttons" ]
        [ keyboardButton [ "undo-move" ] undoMove "Hamleyi Geri Al (M)"
        , keyboardButton [ "undo-level" ] undoLevel "Bölümü Yeniden Başlat (L)"
        ]


arrowKeys : Html msg
arrowKeys =
    div [ class "arrow-buttons" ]
        [ portraitButton [ "arrow-button", "arrow-up" ] "Yusuf" "/portraits/yusuf.jpg"
        , portraitButton [ "arrow-button", "arrow-left" ] "Mustafa" "/portraits/mustafa.jpg"
        , portraitButton [ "arrow-button", "arrow-down" ] "Reyhan" "/portraits/reyhan.jpg"
        , portraitButton [ "arrow-button", "arrow-right" ] "Elif" "/portraits/elif.jpg"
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


portraitButton : List String -> String -> String -> Html msg
portraitButton classes name imagePath =
    button
        [ classList
            (List.append
                [ ( "keyboard-button", True ) ]
                (List.map (\className -> ( className, True )) classes)
            )
        ]
        [ img [ Html.Attributes.src imagePath, alt name, class "arrow-portrait" ] [] ]
