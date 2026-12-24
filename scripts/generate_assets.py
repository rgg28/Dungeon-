from PIL import Image

PALETTE = {
    '.': (0, 0, 0, 0),       # Transparente
    'K': (20, 18, 29, 255),  # Contorno oscuro
    'W': (240, 240, 245, 255),# Blanco / Hueso / Filo
    'S': (160, 170, 185, 255),# Acero / Sombra hueso
    'B': (50, 130, 230, 255), # Armadura Azul (Jugador Local)
    'C': (100, 200, 255, 255),# Brillo Azul
    'G': (50, 200, 110, 255), # Túnica Verde (Jugador Coop / Slime)
    'L': (130, 245, 160, 255),# Brillo Verde
    'R': (210, 55, 65, 255),  # Rojo / Ojos / Rubí
    'Y': (245, 195, 50, 255), # Oro / Cofre
    'O': (140, 85, 45, 255),  # Madera / Mango
    'D': (45, 42, 56, 255),   # Piedra oscura
    'M': (68, 64, 82, 255),   # Piedra media
    'H': (92, 88, 108, 255),  # Piedra clara
}

SPRITES = {
    "player_local": [
        "....KKKKKK......",
        "...KBBBBBBK.....",
        "..KBCCCCCCBK....",
        "..KBKKKKKKBK....",
        "..KBKWWWWKBK....",
        "..KBKWKKWKBK....",
        "...KKKKKKKK.....",
        "..KBBBBBBBBK....",
        ".KBBYBBBBYBBK...",
        ".KBBBBBBBBBBK...",
        ".KBB.KKKK.BBK...",
        "..KK.K..K.KK....",
        ".....K..K.......",
        "....KK..KK......",
        "................",
        "................"
    ],
    "player_coop": [
        ".....KKKK.......",
        "....KGGGGK......",
        "...KGLLLLGK.....",
        "..KGGGGGGGGK....",
        "...KWWWWWWK.....",
        "...KWKWWKWK.....",
        "....KKKKKK......",
        "...KGGGGGGK.....",
        "..KGGYGGYGGK....",
        "..KGGGGGGGGK....",
        "..KG.KKKK.GK....",
        "...K.K..K.K.....",
        ".....K..K.......",
        "....KK..KK......",
        "................",
        "................"
    ],
    "enemy_skeleton": [
        "....KKKKKK......",
        "...KWWWWWWK.....",
        "..KWWWWWWWWK....",
        "..KWKKWWKKWK....",
        "..KWRKWWKRWK....",
        "...KWWWWWWK.....",
        "....KWKWKW......",
        ".....KKKK.......",
        "...KKWWWWKK.....",
        "..KW.WWWW.WK....",
        "..KW.KWWK.WK....",
        "...K.W..W.K.....",
        ".....W..W.......",
        "....KK..KK......",
        "................",
        "................"
    ],
    "enemy_slime": [
        "................",
        "................",
        "................",
        ".....KKKKKK.....",
        "...KKGLLLLGKK...",
        "..KGLLLLLLLLGK..",
        ".KGGGGGGGGGGGGK.",
        ".KGGKKGGGGKKGGK.",
        ".KGGKRGGGGKRGGK.",
        ".KGGGGGGGGGGGGK.",
        "KGGGGGGGGGGGGGGK",
        "KGGGGGGGGGGGGGGK",
        ".KKKKKKKKKKKKKK.",
        "................",
        "................",
        "................"
    ],
    "chest": [
        "................",
        "................",
        "..KKKKKKKKKKKK..",
        ".KOOOOOOOOOOOOK.",
        ".KOYYYYYYYYYYOK.",
        ".KOOOOOOOOOOOOK.",
        ".KKKKKKKKKKKKKK.",
        ".KOOOOYYYYOOOOK.",
        ".KOOOOYKKYOOOOK.",
        ".KOOOOYYYYOOOOK.",
        ".KOOOOOOOOOOOOK.",
        ".KKKKKKKKKKKKKK.",
        "................",
        "................",
        "................",
        "................"
    ],
    "sword": [
        "............KK..",
        "...........KWWK.",
        "..........KWSWK.",
        ".........KWSWK..",
        "........KWSWK...",
        ".......KWSWK....",
        "......KWSWK.....",
        "...KKKWSWK......",
        "..KYYYYYK.......",
        "...KKOKK........",
        "..KOOK..........",
        ".KOOK...........",
        ".KK.............",
        "................",
        "................",
        "................"
    ],
    "floor": [
        "MMMMMMMMMMMMMMMM",
        "MHHHHHHMMHHHHHHM",
        "MHMMMMMMMHMMMMMM",
        "MHMMMMMMMHMMMMMM",
        "MMMMMMMMMMMMMMMM",
        "MMMMMMMMMMMMMMMM",
        "MMMMMHHHHHHMMMMM",
        "MMMMMHMMMMMMMMMM",
        "MMMMMHMMMMMMMMMM",
        "MMMMMMMMMMMMMMMM",
        "MHHHHHHMMHHHHHHM",
        "MHMMMMMMMHMMMMMM",
        "MHMMMMMMMHMMMMMM",
        "MMMMMMMMMMMMMMMM",
        "MMMMMMMMMMMMMMMM",
        "MMMMMMMMMMMMMMMM"
    ],
    "wall": [
        "KKKKKKKKKKKKKKKK",
        "KHHHHHHKKHHHHHHK",
        "KHMMMMMKHMMMMMMK",
        "KHMMMMMKHMMMMMMK",
        "KDDDDDDKKDDDDDDK",
        "KKKKKKKKKKKKKKKK",
        "KHHHKKHHHHHHKKHK",
        "KHMMKHMMMMMMKHMK",
        "KDDDKKDDDDDDKKDK",
        "KKKKKKKKKKKKKKKK",
        "KHHHHHHKKHHHHHHK",
        "KHMMMMMKHMMMMMMK",
        "KDDDDDDKKDDDDDDK",
        "KKKKKKKKKKKKKKKK",
        "KDDDDDDDDDDDDDDK",
        "KKKKKKKKKKKKKKKK"
    ]
}

for name, grid in SPRITES.items():
    img = Image.new("RGBA", (16, 16))
    for y, row in enumerate(grid):
        for x, char in enumerate(row):
            img.putpixel((x, y), PALETTE[char])
    scaled = img.resize((64, 64), Image.Resampling.NEAREST)
    if name == "player_local":
        scaled.save("icon.png")
    scaled.save(f"assets/{name}.png")
