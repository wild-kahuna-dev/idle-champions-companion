using System;
using System.IO;
using Windows.Storage;
using Windows.Graphics.Imaging;
using Windows.Media.Ocr;

class ReadHeading {
    static T WaitFor<T>(Windows.Foundation.IAsyncOperation<T> op) {
        var state = (Windows.Foundation.IAsyncInfo)op;
        for(int tick=0;tick<300 && state.Status==Windows.Foundation.AsyncStatus.Started;tick++) System.Threading.Thread.Sleep(10);
        return op.GetResults();
    }
    static int Main(string[] args) {
        if (args.Length != 1) return 1;
        try {
            var file = WaitFor(StorageFile.GetFileFromPathAsync(args[0]));
            using (var stream = WaitFor(file.OpenReadAsync())) {
                var decoder = WaitFor(BitmapDecoder.CreateAsync(stream));
                using (var bitmap = WaitFor(decoder.GetSoftwareBitmapAsync())) {
                    var engine = OcrEngine.TryCreateFromUserProfileLanguages();
                    if (engine == null) return 2;
                    var result = WaitFor(engine.RecognizeAsync(bitmap));
                    
                    File.WriteAllText(args[0]+".txt",result.Text);
                }
            }
            return 0;
        } catch(Exception e) { Console.Error.WriteLine(e.GetBaseException().Message); return 4; }
    }
}

