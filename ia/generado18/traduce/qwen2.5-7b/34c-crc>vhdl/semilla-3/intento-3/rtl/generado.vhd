library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use std.textio.all;

entity crc_paralelo is
    generic (
        W : natural := 32;                       -- grado del polinomio
        D : natural := 8;                        -- bits de mensaje por ciclo
        POLY : unsigned(W-1 downto 0) := X"04C11DB7";  -- G(x) sin el término x^W
        INIT : unsigned(W-1 downto 0) := X"FFFFFFFF";
        XOROUT : unsigned(W-1 downto 0) := X"FFFFFFFF";
        REFLEJADO : boolean := true;                -- 1: el bit 0 de cada palabra va primero
        RESIDUO : unsigned(W-1 downto 0) := X"DEBB20E3" -- estado tras mensaje + CRC correctos
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        inicio : in std_logic;     -- primera palabra de un mensaje: parte de INIT
        dato : in unsigned(D-1 downto 0);
        dato_val : in std_logic;
        crc : out unsigned(W-1 downto 0);        -- CRC de lo recibido hasta ahora
        residuo_ok : out std_logic              -- el mensaje llegó con su CRC y sin errores
    );
end entity;

architecture Behavioral of crc_paralelo is

    function refleja(v : in unsigned(W-1 downto 0)) return unsigned is
        variable result : unsigned(W-1 downto 0);
    begin
        for i in 0 to W-1 loop
            result(i) := v(W-1-i);
        end loop;
        return result;
    end function;

    constant POLY_R : unsigned(W-1 downto 0) := refleja(POLY);

    signal estado : unsigned(W-1 downto 0);

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                estado <= INIT;
            elsif dato_val = '1' then
                estado <= siguiente(estado, to_unsigned(to_integer(dato), W));
            elsif inicio = '1' then
                estado <= INIT;
            end if;
        end if;
    end process;

    crc <= estado xor XOROUT;
    residuo_ok <= (estado = RESIDUO);

    function siguiente(s : in unsigned(W-1 downto 0); d : in unsigned(D-1 downto 0)) return unsigned is
        variable fb : std_logic;
        variable result : unsigned(W-1 downto 0);
    begin
        if REFLEJADO then            -- desplaza a la derecha
            fb := s(0) xor d(D-1);
            result := (s >> 1) xor ((fb and POLY_R) or (others => '0'));
        else                        -- desplaza a la izquierda
            fb := s(W-1) xor d(0);
            result := (s << 1) xor ((fb and POLY) or (others => '0'));
        end if;
        return result;
    end function;

end architecture Behavioral;
