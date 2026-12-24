-- Codificador convolucional de tasa 1/2 en VHDL-2008 (igual que codconv.v).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity codconv is
    generic (
        K  : positive := 7;
        G0 : natural := 8#171#;
        G1 : natural := 8#133#
    );
    port (
        clk     : in  std_logic;
        rst     : in  std_logic;
        inicio  : in  std_logic;
        val_ent : in  std_logic;
        u       : in  std_logic;
        c0      : out std_logic;
        c1      : out std_logic;
        val_sal : out std_logic
    );
end entity;

architecture rtl of codconv is
    signal s : std_logic_vector(K - 2 downto 0);
begin
    process (clk)
        variable r : std_logic_vector(K - 1 downto 0);
    begin
        if rising_edge(clk) then
            r := u & s;
            if rst = '1' or inicio = '1' then
                s <= (others => '0');
            elsif val_ent = '1' then
                s <= r(K - 1 downto 1);
            end if;
            c0 <= xor (r and std_logic_vector(to_unsigned(G0, K)));
            c1 <= xor (r and std_logic_vector(to_unsigned(G1, K)));
            val_sal <= val_ent and not rst and not inicio;
        end if;
    end process;
end architecture;
