sounds = {}
local frequencies = {210,330,523,659,784,988,160,120,880,440}
for j = 1,#frequencies do
  sounds[j] = {frequency = frequencies[j],sustain = 0.08,decay = 0.08,amplification = 0.2,waveform = j == 8 and "sawtooth" or "triangle"}
end
sounds[8] = {frequency = 240,frequencySweep = -600,sustain = 0.3,decay = 0.2,amplification = 0.2,waveform = "sawtooth"}
