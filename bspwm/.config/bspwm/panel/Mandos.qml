import QtQuick 2.15
Row {
    spacing: 10 * s; enabled: !!est.d.titulo
    Boton { radius: 12 * s; icono: "󰒮"; onPulsado: est.musica("previous") }
    Boton { radius: 12 * s; width: 64 * s; base: "#c8adff"; tinta: "#16161e"; icono: est.d.suena ? "󰏤" : "󰐊"; onPulsado: est.musica("play-pause") }
    Boton { radius: 12 * s; icono: "󰒭"; onPulsado: est.musica("next") }
}
