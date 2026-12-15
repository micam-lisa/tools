// GhidraScript: decompile only JNI-exported functions of the current program.
// Args: <output.c> [namePrefix ...]  (default prefixes: Java_, JNI_)
// Output is factual RE material (function signatures + pseudocode summaries
// used to write clean-room replacements; never redistribute stock code).
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.DecompInterface;
import ghidra.app.decompiler.DecompileResults;
import ghidra.program.model.listing.Function;
import ghidra.program.model.symbol.Symbol;
import ghidra.program.model.symbol.SymbolIterator;
import java.io.PrintWriter;
import java.io.FileWriter;
import java.util.HashSet;
import java.util.Set;

public class DecompileExports extends GhidraScript {
    @Override
    protected void run() throws Exception {
        String[] args = getScriptArgs();
        String outPath = args.length > 0 ? args[0] : "/tmp/decompiled.c";
        Set<String> wanted = new HashSet<>();
        SymbolIterator syms = currentProgram.getSymbolTable().getExternalSymbols();
        while (syms.hasNext()) {
            Symbol s = syms.next();
            String n = s.getName();
            if (n.startsWith("Java_") || n.startsWith("JNI_")) wanted.add(n);
        }
        // Also include defined entry points exported from this library.
        SymbolIterator dyn = currentProgram.getSymbolTable().getDefinedSymbols();
        while (dyn.hasNext()) {
            Symbol s = dyn.next();
            String n = s.getName();
            if (n.startsWith("Java_") || n.startsWith("JNI_")) wanted.add(n);
        }
        DecompInterface decomp = new DecompInterface();
        decomp.setSimplificationStyle("decompile");
        decomp.openProgram(currentProgram);
        PrintWriter pw = new PrintWriter(new FileWriter(outPath));
        pw.println("// Decompiled JNI exports for " + currentProgram.getName());
        pw.println("// Functions: " + wanted.size());
        for (String name : wanted) {
            Function f = currentProgram.getFunctionManager().getFunctionAt(
                currentProgram.getSymbolTable().getExternalEntryPoint(name));
            // Fallback: search by name
            if (f == null) {
                java.util.Iterator<Function> it =
                    currentProgram.getFunctionManager().getFunctions(true);
                while (it.hasNext()) {
                    Function cand = it.next();
                    if (cand.getName().equals(name)) { f = cand; break; }
                }
            }
            pw.println("\n===== " + name + " =====");
            if (f == null) {
                pw.println("// address not resolved");
                continue;
            }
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
