from pathlib import Path
from PIL import Image

# Directorio raíz del proyecto Godot.
PROJECT_DIR = Path(__file__).resolve().parent.parent
ASSETS_DIR = PROJECT_DIR / "assets"

SPRITE_SIZE = 16
OUTPUT_SIZE = 64

PALETTE = {
    '.': (0, 0, 0, 0),
    'K': (20, 18, 29, 255),
    'W': (240, 240, 245, 255),
    'S': (160, 170, 185, 255),
    'B': (50, 130, 230, 255),
    'C': (100, 200, 255, 255),
    'G': (50, 200, 110, 255),
    'L': (130, 245, 160, 255),
    'R': (210, 55, 65, 255),
    'Y': (245, 195, 50, 255),
    'O': (140, 85, 45, 255),
    'D': (45, 42, 56, 255),
    'M': (68, 64, 82, 255),
    'H': (92, 88, 108, 255),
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


def validate_sprites():
    """Comprueba que todos los sprites tengan dimensiones y colores válidos."""

    for name, grid in SPRITES.items():

        if len(grid) != SPRITE_SIZE:
            raise ValueError(
                f"{name}: tiene {len(grid)} filas; "
                f"se esperaban {SPRITE_SIZE}."
            )

        for y, row in enumerate(grid):

            if len(row) != SPRITE_SIZE:
                raise ValueError(
                    f"{name}: la fila {y + 1} tiene "
                    f"{len(row)} caracteres; "
                    f"se esperaban {SPRITE_SIZE}."
                )

            for x, char in enumerate(row):

                if char not in PALETTE:
                    raise ValueError(
                        f"{name}: carácter desconocido "
                        f"'{char}' en posición ({x}, {y})."
                    )


def generate_sprite(name, grid):
    """Genera un PNG ampliado mediante interpolación de vecino más cercano."""

    image = Image.new(
        "RGBA",
        (SPRITE_SIZE, SPRITE_SIZE),
        (0, 0, 0, 0)
    )

    pixels = image.load()

    for y, row in enumerate(grid):
        for x, char in enumerate(row):
            pixels[x, y] = PALETTE[char]

    # Compatibilidad con versiones antiguas y nuevas de Pillow.
    if hasattr(Image, "Resampling"):
        nearest = Image.Resampling.NEAREST
    else:
        nearest = Image.NEAREST

    scaled = image.resize(
        (OUTPUT_SIZE, OUTPUT_SIZE),
        nearest
    )

    output_path = ASSETS_DIR / f"{name}.png"

    scaled.save(
        output_path,
        format="PNG",
        optimize=True
    )

    print(f"[OK] {output_path.relative_to(PROJECT_DIR)}")

    if name == "player_local":
        icon_path = PROJECT_DIR / "icon.png"

        scaled.save(
            icon_path,
            format="PNG",
            optimize=True
        )

        print("[OK] icon.png")


def main():
    print("Generando recursos de Pixel Coop Dungeon...")

    # Crear automáticamente la carpeta de recursos.
    ASSETS_DIR.mkdir(parents=True, exist_ok=True)

    # Validar todos los sprites antes de generar archivos.
    validate_sprites()

    for name, grid in SPRITES.items():
        generate_sprite(name, grid)

    print()
    print("Generación completada.")
    print(f"Sprites generados: {len(SPRITES)}")
    print(f"Directorio: {ASSETS_DIR}")


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print()
        print(f"[ERROR] {error}")
        raise
