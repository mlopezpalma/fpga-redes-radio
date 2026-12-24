-- Hamming extendido SECDED en VHDL-2008: la misma entidad y el mismo ciclo a
-- ciclo que secded.v. El bit p de pal es la posición de Hamming p.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity secded is
    generic (
        K : positive := 64;
        R : positive := 7;      -- menor R con 2^R >= K + R + 1
        N : positive := 72      -- K + R + 1
    );
    port (
        clk         : in  std_logic;
        rst         : in  std_logic;
        cod_val     : in  std_logic;
        dato        : in  std_logic_vector(K - 1 downto 0);
        pal         : out std_logic_vector(N - 1 downto 0);
        pal_val     : out std_logic;
        dec_val     : in  std_logic;
        recibida    : in  std_logic_vector(N - 1 downto 0);
        corregido   : out std_logic_vector(K - 1 downto 0);
        sindrome    : out std_logic_vector(R - 1 downto 0);
        err_simple  : out std_logic;
        err_doble   : out std_logic;
        dec_val_sal : out std_logic
    );
end entity;

architecture rtl of secded is
    type posiciones_t is array (0 to K - 1) of natural;

    function es_potencia(p : natural) return boolean is
    begin
        return p > 0 and (to_unsigned(p, 16) and to_unsigned(p - 1, 16)) = 0;
    end function;

    function calcula_pos return posiciones_t is      -- posición de cada dato
        variable r : posiciones_t;
        variable cuenta : natural := 0;   -- VHDL no distingue n de N
    begin
        for p in 3 to N - 1 loop
            if not es_potencia(p) then
                r(cuenta) := p;
                cuenta := cuenta + 1;
            end if;
        end loop;
        return r;
    end function;

    constant POS : posiciones_t := calcula_pos;

    function a_bit(c : boolean) return std_logic is
    begin
        if c then return '1'; else return '0'; end if;
    end function;

    -- XOR de las posiciones con el bit j de su número a 1
    function paridad(v : std_logic_vector(N - 1 downto 0); j : natural)
        return std_logic is
        variable a : std_logic := '0';
    begin
        for p in 1 to N - 1 loop
            if (to_unsigned(p, 16)(j)) = '1' then
                a := a xor v(p);
            end if;
        end loop;
        return a;
    end function;
    signal d_r : std_logic_vector(K - 1 downto 0);
    signal r_r : std_logic_vector(N - 1 downto 0);
    signal cv_r, dv_r : std_logic;
begin
    process (clk)
        variable x : std_logic_vector(N - 1 downto 0);
        variable s : unsigned(R - 1 downto 0);
        variable pg, uno, dos : std_logic;
        variable a : std_logic_vector(N - 1 downto 0);
        variable d : std_logic_vector(K - 1 downto 0);
    begin
        if rising_edge(clk) then
            -- registros de entrada
            d_r <= dato;
            r_r <= recibida;
            cv_r <= cod_val and not rst;
            dv_r <= dec_val and not rst;
            -- codificador
            x := (others => '0');
            for i in 0 to K - 1 loop
                x(POS(i)) := d_r(i);
            end loop;
            for j in 0 to R - 1 loop
                x(2 ** j) := paridad(x, j);
            end loop;
            x(0) := xor x(N - 1 downto 1);
            pal <= x;
            -- decodificador
            for j in 0 to R - 1 loop
                s(j) := paridad(r_r, j);
            end loop;
            pg := xor r_r;
            uno := pg and a_bit(s < N);
            dos := ((not pg) and a_bit(s /= 0)) or (pg and a_bit(s >= N));
            a := r_r;
            if uno = '1' then
                a(to_integer(s)) := not a(to_integer(s));
            end if;
            for i in 0 to K - 1 loop
                d(i) := a(POS(i));
            end loop;
            corregido <= d;
            sindrome <= std_logic_vector(s);
            err_simple <= dv_r and uno;
            err_doble <= dv_r and dos;
            if rst = '1' then
                pal_val <= '0';
                dec_val_sal <= '0';
            else
                pal_val <= cv_r;
                dec_val_sal <= dv_r;
            end if;
        end if;
    end process;
end architecture;
