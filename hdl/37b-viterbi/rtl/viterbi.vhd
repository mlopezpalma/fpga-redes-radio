-- Decodificador de Viterbi en VHDL-2008: la misma entidad y el mismo ciclo a
-- ciclo que viterbi.v. Las ACS son un bucle dentro del proceso.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity viterbi is
    generic (
        K   : positive := 7;
        G0  : natural := 8#171#;
        G1  : natural := 8#133#;
        Q   : positive := 3;
        W   : positive := 9;
        A   : positive := 9;
        PEN : natural := 85      -- (K - 1) * 2 * (2^Q - 1) + 1
    );
    port (
        clk     : in  std_logic;
        rst     : in  std_logic;
        inicio  : in  std_logic;
        val_ent : in  std_logic;
        r0      : in  std_logic_vector(Q - 1 downto 0);
        r1      : in  std_logic_vector(Q - 1 downto 0);
        fin     : in  std_logic;
        val_sal : out std_logic;
        bit_sal : out std_logic;
        pos_sal : out std_logic_vector(A - 1 downto 0);
        ocupado : out std_logic
    );
end entity;

architecture rtl of viterbi is
    constant NEST : positive := 2 ** (K - 1);  -- estados (S chocaría con s)
    subtype metrica is unsigned(W - 1 downto 0);
    type metricas_t is array (0 to NEST - 1) of metrica;
    type ramas_t is array (0 to NEST - 1, 0 to 1) of natural range 0 to 3;
    type mem_t is array (0 to 2 ** A - 1) of std_logic_vector(NEST - 1 downto 0);

    function paridad(v : natural) return natural is
        variable u : unsigned(31 downto 0) := to_unsigned(v, 32);
        variable p : natural := 0;
    begin
        for i in 0 to 31 loop
            if u(i) = '1' then p := 1 - p; end if;
        end loop;
        return p;
    end function;

    function y_bits(a, b : natural) return natural is      -- a AND b bit a bit
    begin
        return to_integer(to_unsigned(a, 32) and to_unsigned(b, 32));
    end function;

    -- pareja de bits esperada (2·c0 + c1) en cada rama: desde P0 y desde P0 + 1
    function calcula_ramas return ramas_t is
        variable r : ramas_t;
        variable reg : natural;
    begin
        for j in 0 to NEST - 1 loop
            for b in 0 to 1 loop
                reg := (j / 2 ** (K - 2)) * 2 ** (K - 1) + ((2 * j) mod NEST) + b;
                r(j, b) := 2 * paridad(y_bits(reg, G0)) + paridad(y_bits(reg, G1));
            end loop;
        end loop;
        return r;
    end function;

    constant RAMA : ramas_t := calcula_ramas;
    constant LMAX : natural := 2 ** Q - 1;

    signal m      : metricas_t;
    signal mem    : mem_t;
    signal dout   : std_logic_vector(NEST - 1 downto 0);
    signal t      : unsigned(A downto 0);
    signal ptr    : unsigned(A - 1 downto 0);
    signal quedan : unsigned(A downto 0);
    signal limite : unsigned(A downto 0);
    signal dval   : std_logic;
    signal dpos   : unsigned(A - 1 downto 0);
    signal s      : unsigned(K - 2 downto 0);
begin
    process (clk)
        type bm_t is array (0 to 3) of metrica;
        variable bm : bm_t;
        variable d0, d1 : natural;
        variable x, y, dif : metrica;
        variable dec : std_logic_vector(NEST - 1 downto 0);
        variable nueva : metricas_t;
    begin
        if rising_edge(clk) then
            -- métricas de rama
            d0 := to_integer(unsigned(r0));
            d1 := to_integer(unsigned(r1));
            bm(0) := to_unsigned(d0 + d1, W);
            bm(1) := to_unsigned(d0 + LMAX - d1, W);
            bm(2) := to_unsigned(LMAX - d0 + d1, W);
            bm(3) := to_unsigned(2 * LMAX - d0 - d1, W);
            -- ACS de todos los estados
            for j in 0 to NEST - 1 loop
                x := m((2 * j) mod NEST) + bm(RAMA(j, 0));
                y := m((2 * j) mod NEST + 1) + bm(RAMA(j, 1));
                dif := x - y;
                if dif(W - 1) = '0' and dif /= 0 then
                    dec(j) := '1';
                    nueva(j) := y;
                else
                    dec(j) := '0';
                    nueva(j) := x;
                end if;
            end loop;
            -- memoria de decisiones
            if val_ent = '1' and inicio = '0' then
                mem(to_integer(t(A - 1 downto 0))) <= dec;
            end if;
            dout <= mem(to_integer(ptr));

            if rst = '1' then
                t <= (others => '0');
                quedan <= (others => '0');
                dval <= '0';
                val_sal <= '0';
            else
                if inicio = '1' then
                    m <= (others => to_unsigned(PEN, W));
                    m(0) <= (others => '0');
                    t <= (others => '0');
                elsif val_ent = '1' then
                    m <= nueva;
                    t <= t + 1;
                end if;
                if fin = '1' then
                    ptr <= t(A - 1 downto 0) - 1;
                    quedan <= t;
                    limite <= t - (K - 1);
                    s <= (others => '0');
                    dval <= '0';
                elsif quedan /= 0 then
                    ptr <= ptr - 1;
                    quedan <= quedan - 1;
                    dval <= '1';
                    dpos <= ptr;
                else
                    dval <= '0';
                end if;
                if dval = '1' and fin = '0' then
                    bit_sal <= s(K - 2);
                    pos_sal <= std_logic_vector(dpos);
                    val_sal <= '1' when ('0' & dpos) < limite else '0';
                    s <= s(K - 3 downto 0) & dout(to_integer(s));
                else
                    val_sal <= '0';
                end if;
            end if;
        end if;
    end process;

    ocupado <= '1' when quedan /= 0 or dval = '1' else '0';
end architecture;
