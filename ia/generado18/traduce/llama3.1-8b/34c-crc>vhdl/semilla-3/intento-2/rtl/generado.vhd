library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity crc_paralelo is
    generic (
        W : natural := 32; -- grado del polinomio
        D : natural := 8;   -- bits de mensaje por ciclo
        POLY : natural range 0 to (2**W-1) := 16#04C11DB7#;  -- G(x) sin el término x^W
        INIT : natural range 0 to (2**W-1) := (2**W-1);
        XOROUT : natural range 0 to (2**W-1) := (2**W-1);
        REFLEJADO : boolean := true; -- 1: el bit 0 de cada palabra va primero
        RESIDUO : natural range 0 to (2**W-1) := 16#DEBB20E3#  -- estado tras mensaje + CRC correctos
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        inicio : in std_logic;     -- primera palabra de un mensaje: parte de INIT
        dato : in std_logic_vector(D-1 downto 0);
        dato_val : in std_logic;
        crc : out std_logic_vector(W-1 downto 0);   -- CRC de lo recibido hasta ahora
        residuo_ok : out std_logic;  -- el mensaje llegó con su CRC y sin errores
    );
end crc_paralelo;

architecture Behavioral of crc_paralelo is

    function refleja(v : in natural) return natural is
        variable i : natural;
        variable res : natural := (2**W-1);
    begin
        for i in 0 to W-1 loop
            res := (res xor (v(W-1-i) and 1)) or ((res(W-1-i) and 1));
        end loop;
        return res;
    end function;

    constant POLY_R : natural := refleja(POLY);
    
    function siguiente(s : in natural; d : in std_logic_vector(D-1 downto 0)) return natural is
        variable i : natural;
        variable fb : boolean;
    begin
        if REFLEJADO then
            for i in 0 to D-1 loop
                fb := s(0) xor d(i);
                s := (s(W-2 downto 0) & ('0')) or ((fb and POLY_R));
            end loop;
        else
            for i in 0 to D-1 loop
                fb := s(W-1) xor d(D-1-i);
                s := (s(0) & '0') or ((fb and POLY) or (s(W-2 downto 1)));
            end loop;
        end if;
        return s;
    end function;

    signal estado : natural range 0 to (2**W-1);

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                estado <= INIT;
            elsif dato_val = '1' then
                estado <= siguiente(estado, dato);
            elsif inicio = '1' then
                estado <= INIT;
            end if;
        end if;
    end process;

    crc <= std_logic_vector(unsigned(estado) xor unsigned(XOROUT));
    residuo_ok <= (estado = RESIDUO);

end Behavioral;
