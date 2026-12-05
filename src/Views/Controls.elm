module Views.Controls exposing (..)

import Html exposing (..)
import Html.Attributes exposing (alt, class, classList, src)
import Html.Events exposing (onMouseDown)


undoButtons : { undoMove : msg, undoLevel : msg } -> Html msg
undoButtons { undoMove, undoLevel } =
    div [ class "undo-buttons" ]
        [ keyboardButton [ "undo-move" ] undoMove "Hamleyi Geri Al (M)"
        , keyboardButton [ "undo-level" ] undoLevel "Bölümü Yeniden Başlat (L)"
        ]


arrowKeys : { up : msg, right : msg, down : msg, left : msg } -> Html msg
arrowKeys { up, right, down, left } =
    div [ class "arrow-buttons" ]
        [ portraitButton [ "arrow-button", "arrow-up" ] up "Yusuf" "/portraits/yusuf.jpg"
        , portraitButton [ "arrow-button", "arrow-left" ] left "Mustafa" "/portraits/mustafa.jpg"
        , portraitButton [ "arrow-button", "arrow-down" ] down "Reyhan" "/portraits/reyhan.jpg"
        , portraitButton [ "arrow-button", "arrow-right" ] right "Elif" "/portraits/elif.jpg"
        ]



-- HELPERS


keyboardButton : List String -> msg -> String -> Html msg
keyboardButton classes msg label =
    let
        defaultClasses =
            [ ( "keyboard-button", True ) ]

        customClasses =
            (List.map (\className -> ( className, True )) classes)
    in
        button
            [ classList (List.append defaultClasses customClasses)
            , onMouseDown msg
            ]
            [ text label ]


portraitButton : List String -> msg -> String -> String -> Html msg
portraitButton classes msg name imagePath =
    button
        [ classList
            (List.append
                [ ( "keyboard-button", True ) ]
                (List.map (\className -> ( className, True )) classes)
            )
        , onMouseDown msg
        ]
        [ img [ src imagePath, alt name, class "arrow-portrait" ] [] ]
