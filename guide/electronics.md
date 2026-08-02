# Electronics basics: LEDs and resistors

Background for the Arduino, Pico, and micro:bit guides. It covers the one calculation you need for an LED: picking the resistor that limits its current.

---

## Ohm's law

```
V = I × R
```

- **V** is voltage in volts.
- **I** is current in amps. 10 mA = 0.010 A.
- **R** is resistance in ohms (Ω).

A resistor lets through `I = V / R` of current when a voltage `V` is across it. A bigger `R` gives less current.

---

## Why an LED needs a resistor

An LED turns on at a fixed forward voltage, about 2 V for red. Once it is on, its voltage barely changes, but its current rises fast. With nothing to limit it, the current keeps climbing until the LED or the pin is damaged.

A resistor in series fixes this. The supply voltage is shared between them:

```
supply V = LED V + resistor V
```

So the resistor gets what is left over:

```
resistor V = supply V − LED V
```

---

## The formula

Apply Ohm's law to the resistor, using the voltage it gets:

```
R = (supply V − LED V) / desired current
```

Example: red LED on a 5 V Uno, aiming for 10 mA.

1. Resistor voltage: 5 V − 2 V = 3 V
2. Current: 10 mA = 0.010 A
3. Resistor: 3 V ÷ 0.010 A = 300 Ω
4. Use the next standard value: **330 Ω**

Work it through with the supply voltage, not a fixed 2 V. Using 2 V for the resistor is only right when the supply is 4 V.

---

## Standard resistor values

Resistors come in set values. Pick the standard value at or above the calculated number. That keeps the current at or below your target.

Common values: 100, 120, 150, 180, **220**, 270, 330, 470, 1k Ω.

---

## Desired current

This is a choice, not a datasheet value. It sets the LED's brightness and the stress on the LED and the pin.

- **10–15 mA:** bright, safe, a good default.
- **20 mA:** the usual maximum for a small LED. Design below it.
- Stay within the pin's limit. For the Uno, Arduino recommends 20 mA per pin, with an absolute maximum of 40 mA.

---

## Typical LED voltages

Forward voltage depends on the color. The values below are typical. Measure your own LEDs when you can.

| Color | Typical V |
| :--- | :--- |
| Red | ~1.8–2.2 V |
| Yellow | ~2.0–2.2 V |
| Green | ~2.0–3.0 V |
| Blue | ~3.0–3.4 V |
| White | ~3.0–3.4 V |

---

## Measuring the forward voltage

1. Set the multimeter to **diode mode** (the diode symbol).
2. Red probe on the long leg (anode), black probe on the short leg (cathode).
3. Read the display. About 2.0 V (or 2000 mV) is normal for red.
4. If the display shows "OL" or nothing, swap the probes. If it still shows nothing, the LED is faulty.

The meter's test current is much lower than 10 mA, so its reading runs a little low.

---

## Example: red LED on an Uno

Parts: 1 red LED, 1 × 220 Ω resistor, jumper wires, breadboard.

```
   Uno                      Breadboard
 ┌─────────┐
 │       13├───①────┐
 │         │         [ 220 Ω ]  resistor across the rows
 │         │         ②    ③
 │         │              │
 │         │          ┌───┴───┐
 │         │          │  LED  │  long leg (+) on row ③
 │         │          └───┬───┘  short leg (−) on row ④
 │         │              │
 │       GND├───④────────┘
 └─────────┘
```

Schematic version:

```
Pin 13 ──[ 220 Ω ]──▶|── GND
```

Wires:
1. Uno **pin 13** → breadboard row ②
2. Resistor **220 Ω** from row ② to row ③
3. LED **long leg (+)** in row ③
4. LED **short leg (−)** in row ④, and a jumper from row ④ to Uno **GND**

Current at 5 V with a 2 V LED: `3 V ÷ 220 Ω ≈ 14 mA`.

The resistor can go on either side of the LED. It only has to be in series with it.

---

## Why 220 Ω

220 Ω is the next standard value above the calculated number for a red LED on 5 V. It gives about 14 mA, which is bright and within the pin's recommended 20 mA. It is also a very common value, so it is easy to find in kits.

A larger resistor just makes the LED dimmer.

---

## Pin voltage and current

- **Uno:** 5 V logic. HIGH is about 5 V. Recommended about 20 mA per pin, absolute maximum 40 mA.
- **Pico:** 3.3 V logic. Check the RP2040/RP2350 datasheet for per-pin current at the drive strength you use.
- **micro:bit V2:** 3.3 V logic. Check the nRF52833 datasheet and micro:bit's pin documentation.

For a 3.3 V board, the same formula applies with 3.3 V as the supply. Blue and white LEDs (about 3.2 V) leave almost no voltage for the resistor, so drive them from 5 V or use a driver.

---

## When the formula does not apply

The formula works for an LED in series with one resistor, on a steady supply. It does not work for:

- **Motors:** coil resistance is small, and the motor generates a voltage (back-EMF) that changes with speed and load. Use a driver, a separate supply, and a flyback diode.
- **Mains appliances (fridge, TV):** they run on 120 V or 230 V AC and contain many nonlinear parts. Use a commercial relay or smart plug rated for the load, or a qualified electrician.
- **Other nonlinear parts** such as transistors and diodes: use the datasheet.

Ohm's law applies to any resistor. The LED formula is a shortcut that works because an LED's voltage stays nearly fixed once it turns on.
