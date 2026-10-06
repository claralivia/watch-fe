using System;
using System.Collections.Concurrent;
using System.Runtime.InteropServices.WindowsRuntime;
using System.Threading;
using Windows.Devices.Bluetooth.Advertisement;

class BleScan {
    static void Main(string[] args) {
        int segundos = args.Length > 0 ? int.Parse(args[0]) : 20;
        var vistos = new ConcurrentDictionary<string, string>();
        int total = 0;
        var w = new BluetoothLEAdvertisementWatcher();
        w.ScanningMode = BluetoothLEScanningMode.Active;
        w.Received += (s, e) => {
            Interlocked.Increment(ref total);
            string nome = e.Advertisement.LocalName ?? "";
            bool ancs = false;
            foreach (var sec in e.Advertisement.DataSections) {
                if (sec.DataType == 0x15) {
                    var rd = Windows.Storage.Streams.DataReader.FromBuffer(sec.Data); byte[] b = new byte[sec.Data.Length]; rd.ReadBytes(b);
                    if (BitConverter.ToString(b).Replace("-", "").Contains("D0002D121E4B0FA4994ECEB531F40579")) ancs = true;
                }
            }
            if (nome.Contains("WatchBridge") || nome.Contains("Galaxy Watch") || ancs) {
                string k = e.BluetoothAddress.ToString("X12");
                vistos[k + nome + ancs] = string.Format("endereco={0} nome='{1}' pede ANCS={2} sinal={3} dBm", k, nome, ancs, e.RawSignalStrengthInDBm);
            }
        };
        w.Start();
        Console.WriteLine("Escaneando por " + segundos + " s...");
        Thread.Sleep(segundos * 1000);
        w.Stop();
        Console.WriteLine("Anuncios BLE recebidos no total: " + total + " (status: " + w.Status + ")");
        if (vistos.Count == 0) Console.WriteLine("Nenhum anuncio do relogio encontrado.");
        foreach (var v in vistos.Values) Console.WriteLine("RELOGIO: " + v);
    }
}
