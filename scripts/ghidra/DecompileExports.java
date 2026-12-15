// GhidraScript: decompile only JNI-exported functions of the current program.
// Args: <output.c> [namePrefix ...]  (default prefixes: Java_, JNI_)
// Output is factual RE material (function signatures + pseudocode summaries
// used to write clean-room replacements; never redistribute stock code).
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.DecompInterface;
import ghidra.app.decompiler.DecompileResults;
import ghidra.program.model.listing.Function;
import java.io.PrintWriter;
import java.io.FileWriter;

public class DecompileExports extends GhidraScript {
    @Override
    protected void run() throws Exception {
        String[] args = getScriptArgs();
        String outPath = args.length > 0 ? args[0] : "/tmp/decompiled.c";
        java.util.List<Function> targets = new java.util.ArrayList<>();
        java.util.Iterator<Function> all =
            currentProgram.getFunctionManager().getFunctions(true);
        while (all.hasNext()) {
            Function f = all.next();
            String n = f.getName();
            if (n.startsWith("Java_") || n.startsWith("JNI_")) targets.add(f);
        }
        DecompInterface decomp = new DecompInterface();
        decomp.setSimplificationStyle("decompile");
        decomp.openProgram(currentProgram);
        PrintWriter pw = new PrintWriter(new FileWriter(outPath));
        pw.println("// Decompiled JNI exports for " + currentProgram.getName());
        pw.println("// Functions: " + wanted.size());
        pw.println("// Functions: " + targets.size());
        for (Function f : targets) {
            String name = f.getName();
            pw.println("\n===== " + name + " =====");
            DecompileResults res = decomp.decompileFunction(f, 60, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                pw.println(res.getDecompiledFunction().getC());
            } else {
                pw.println("// decompile failed or timed out");
            }
        }
        pw.close();
        decomp.dispose();
    }
}
