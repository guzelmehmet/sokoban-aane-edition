module Views.Level exposing (renderLevel)

import Array exposing (Array)
import Data.Level as Level exposing (Level)
import Html exposing (..)
import Html.Attributes exposing (class, style)
import Html.Events exposing (on)
import Json.Decode as Decode
import Views.GameElement


renderLevel : Bool -> (Float -> Float -> msg) -> (Float -> Float -> msg) -> msg -> Level -> Html msg
renderLevel swipeEnabled onSwipeStart onSwipeEnd onSwipeCancel level =
    let
        swipeEvents =
            if swipeEnabled then
                [ on "pointerdown"
                    (Decode.map2 onSwipeStart
                        (Decode.field "clientX" Decode.float)
                        (Decode.field "clientY" Decode.float)
                    )
                , on "pointerup"
                    (Decode.map2 onSwipeEnd
                        (Decode.field "clientX" Decode.float)
                        (Decode.field "clientY" Decode.float)
                    )
                , on "pointercancel" (Decode.succeed onSwipeCancel)
                , style "touch-action" "none"
                ]

            else
                []
    in
    div
        (class "grid" :: swipeEvents)
        (Level.getGrid level
            |> Array.toList
            |> List.map Views.GameElement.renderGameElement
        )
