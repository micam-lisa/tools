// GhidraScript: decompile JNI exports plus their call-graph neighbourhood.
// Args: <output.c> [maxDepth] [maxFunctions]
// BFS from Java_/JNI_ entry functions over getCalledFunctions().
// Pseudocode is RE material (CI artifacts only, never committed); used to
// write clean-room replacements from observed behaviour.
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.DecompInterface;
import ghidra.app.decompiler.DecompileResults;
import ghidra.program.model.listing.Function;
import java.io.PrintWriter;
import java.io.FileWriter;
import java.util.*;

public class DecompileDeep extends GhidraScript {
    @Override
    protected void run() throws Exception {
        String[] args = getScriptArgs();
        String outPath = args.length > 0 ? args[0] : "/tmp/deep.c";
        int maxDepth = args.length > 1 ? Integer.parseInt(args[1]) : 2;
        int maxFunctions = args.length > 2 ? Integer.parseInt(args[2]) : 400;

        Map<Function, Integer> depthOf = new LinkedHashMap<>();
        ArrayDeque<Function> queue = new ArrayDeque<>();
        Iterator<Function> all = currentProgram.getFunctionManager().getFunctions(true);
        while (all.hasNext()) {
            Function f = all.next();
            String n = f.getName();
            if (n.startsWith("Java_") || n.startsWith("JNI_")) {
                depthOf.put(f, 0);
                queue.add(f);
            }
        }
        while (!queue.isEmpty() && depthOf.size() < maxFunctions) {
            Function f = queue.poll();
            int d = depthOf.get(f);
            if (d >= maxDepth) continue;
            for (Function callee : f.getCalledFunctions(monitor)) {
                if (!depthOf.containsKey(callee)) {
                    depthOf.put(callee, d + 1);
                    queue.add(callee);
                    if (depthOf.size() >= maxFunctions) break;
                }
            }
        }

        DecompInterface decomp = new DecompInterface();
        decomp.setSimplificationStyle("decompile");
        decomp.openProgram(currentProgram);
        PrintWriter pw = new PrintWriter(new FileWriter(outPath));
        pw.println("// Deep decompile (JNI + depth " + maxDepth + " callees) for "
            + currentProgram.getName() + " — functions: " + depthOf.size());
        for (Map.Entry<Function, Integer> e : depthOf.entrySet()) {
            Function f = e.getKey();
            pw.println("\n===== [depth " + e.getValue() + "] " + f.getName()
                + " @ " + f.getEntryPoint() + " =====");
            DecompileResults res = decomp.decompileFunction(f, 45, monitor);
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
