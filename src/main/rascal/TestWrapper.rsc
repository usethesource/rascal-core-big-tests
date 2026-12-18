module TestWrapper

import IO;
import List;
import String;
import ValueIO;
import util::Eval;

int main(
    str testModules = "",
    str encodedPathConfig = ""
    ) {
    int result = 0;
    mnames = split(",", testModules);
    pcfg = readTextValueString(#PathConfig, fromBase64(encodedPathConfig));
    RascalRuntime eval = createRascalRuntime(pcfg=pcfg);
    for (str mname <- mnames) {
        failed = [r.message | r:testResult(_, false, _) <- eval.runTests(mname)];
        result += size(failed);

        for (m <- failed) {
            print(m);
        }
    }

    return result;
}
