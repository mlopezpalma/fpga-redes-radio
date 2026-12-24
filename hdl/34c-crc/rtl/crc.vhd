-- CRC paralelo en VHDL-2008: la misma entidad y el mismo ciclo a ciclo que crc.v.
library ieee;
use ieee.std_logic_1164.all;

entity crc_paralelo is
    generic (
        W         : positive := 32;
        D         : positive := 8;
        POLY      : std_logic_vector := x"04C11DB7";
        INIT      : std_logic_vector := x"FFFFFFFF";
        XOROUT    : std_logic_vector := x"FFFFFFFF";
        REFLEJADO : natural := 1;
        RESIDUO   : std_logic_vector := x"DEBB20E3"
    );
    port (
        clk        : in  std_logic;
        rst        : in  std_logic;
        inicio     : in  std_logic;
        dato       : in  std_logic_vector(D - 1 downto 0);
        dato_val   : in  std_logic;
        crc        : out std_logic_vector(W - 1 downto 0);
        residuo_ok : out std_logic
    );
end entity;

architecture rtl of crc_paralelo is
    subtype palabra is std_logic_vector(W - 1 downto 0);
    subtype entrada is std_logic_vector(D - 1 downto 0);
    -- los genéricos sin rango se copian a W - 1 downto 0
    constant P  : palabra := POLY;
    constant I0 : palabra := INIT;
    constant XO : palabra := XOROUT;
    constant RS : palabra := RESIDUO;

    function refleja(v : palabra) return palabra is
        variable r : palabra;
    begin
        for i in 0 to W - 1 loop
            r(i) := v(W - 1 - i);
        end loop;
        return r;
    end function;

    constant P_R : palabra := refleja(P);

    function siguiente(s0 : palabra; m : entrada) return palabra is
        variable s  : palabra := s0;
        variable fb : std_logic;
    begin
        for i in 0 to D - 1 loop
            if REFLEJADO = 1 then
                fb := s(0) xor m(i);
                s  := '0' & s(W - 1 downto 1);
                if fb = '1' then s := s xor P_R; end if;
            else
                fb := s(W - 1) xor m(D - 1 - i);
                s  := s(W - 2 downto 0) & '0';
                if fb = '1' then s := s xor P; end if;
            end if;
        end loop;
        return s;
    end function;

    signal estado : palabra := I0;
begin
    process (clk)
        variable base : palabra;
    begin
        if rising_edge(clk) then
            base := I0 when inicio = '1' else estado;
            if rst = '1' then
                estado <= I0;
            elsif dato_val = '1' then
                estado <= siguiente(base, dato);
            elsif inicio = '1' then
                estado <= I0;
            end if;
        end if;
    end process;

    crc <= estado xor XO;
    residuo_ok <= '1' when estado = RS else '0';
end architecture;
