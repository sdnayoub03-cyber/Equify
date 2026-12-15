import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const proofBucket = 'equify-proofs';
const proofMaxBytes = 2097152;
String proofPath(String assignmentId) => '$assignmentId/proof.jpg';

/// Re-encode pixels into a new RGB image; never retain EXIF/GPS or other metadata.
Uint8List prepareProof(Uint8List input) {
  if (input.lengthInBytes > 25 * 1024 * 1024) {
    throw const FormatException('Photo trop volumineuse.');
  }
  final decoded = img.decodeImage(input);
  if (decoded == null) throw const FormatException('Format non reconnu. Choisis une photo JPEG ou PNG.');
  final oriented = img.bakeOrientation(decoded);
  final reduced = oriented.width >= oriented.height
      ? (oriented.width > 1600 ? img.copyResize(oriented, width: 1600) : oriented)
      : (oriented.height > 1600 ? img.copyResize(oriented, height: 1600) : oriented);
  final clean = img.Image(width: reduced.width, height: reduced.height, numChannels: 3);
  img.fill(clean, color: img.ColorRgb8(255, 255, 255));
  img.compositeImage(clean, reduced);
  Uint8List result = img.encodeJpg(clean, quality: 82);
  for (int quality = 72; result.length > proofMaxBytes && quality >= 32; quality -= 10) {
    result = img.encodeJpg(clean, quality: quality);
  }
  if (result.length > proofMaxBytes) throw const FormatException('Photo trop volumineuse.');
  return result;
}

class PhotoProofPage extends StatefulWidget {
  const PhotoProofPage({super.key, required this.assignmentId, required this.title,
    required this.canEdit, required this.userId, required this.prefs});
  final String assignmentId, title, userId;
  final bool canEdit;
  final SharedPreferences prefs;
  @override
  State<PhotoProofPage> createState() => _PhotoProofPageState();
}

class _PhotoProofPageState extends State<PhotoProofPage> {
  final storage = Supabase.instance.client.storage.from(proofBucket);
  final picker = ImagePicker();
  Uint8List? photo, candidate;
  bool busy = true, loaded = false;
  String? error;
  String get path => proofPath(widget.assignmentId);
  String get pendingKey => 'proof_picker_${widget.userId}';
  bool get sameSession => Supabase.instance.client.auth.currentUser?.id == widget.userId;
  @override
  void initState() {
    super.initState();
    load();
  }
  void setError(Object e) {
    if (mounted) setState(() => error = e is FormatException ? e.message : 'Opération impossible. Vérifie Internet et tes autorisations, puis réessaie.');
  }
  Future<void> load() async {
    if (!mounted) return;
    setState(() {busy=true;error=null;loaded=false;});
    try {
      final objects = await storage.list(path: widget.assignmentId, searchOptions: const SearchOptions(search:'proof.jpg'));
      final exists = objects.any((o) => o.name == 'proof.jpg');
      final bytes = exists ? await storage.download(path) : null;
      if (!sameSession || !mounted) return;
      setState(() {photo=bytes;loaded=true;});
      // Android may kill the activity while the photo picker is open.
      if (widget.canEdit && widget.prefs.getString(pendingKey) == widget.assignmentId) {
        try {
          final lost = await picker.retrieveLostData();
          if (!lost.isEmpty && lost.files?.isNotEmpty == true) {
            final result = await compute(prepareProof, await lost.files!.first.readAsBytes());
            if (mounted && sameSession) setState(() => candidate=result);
          }
        } finally { await widget.prefs.remove(pendingKey); }
      }
    } catch(e) {setError(e);}
    finally {if(mounted)setState(()=>busy=false);}
  }
  Future<void> choose(ImageSource source) async {
    if (busy || !widget.canEdit || !sameSession) return;
    setState(() {busy=true;error=null;});
    try {
      await widget.prefs.setString(pendingKey, widget.assignmentId);
      final file = await picker.pickImage(source:source,maxWidth:2000,maxHeight:2000,imageQuality:92);
      if (file != null) {
        if (await file.length() > 25*1024*1024) throw const FormatException('Photo trop volumineuse.');
        final prepared = await compute(prepareProof,await file.readAsBytes());
        if (mounted && sameSession) setState(()=>candidate=prepared);
      }
    } catch(e) {setError(e);}
    finally {
      await widget.prefs.remove(pendingKey);
      if(mounted)setState(()=>busy=false);
    }
  }
  Future<void> upload() async {
    final bytes = candidate;
    if (busy || bytes==null || !widget.canEdit || !sameSession) return;
    setState(() {busy=true;error=null;});
    try {
      await storage.uploadBinary(path,bytes,fileOptions:const FileOptions(contentType:'image/jpeg',upsert:true,cacheControl:'0'));
      if(mounted && sameSession) setState(() {photo=bytes;candidate=null;});
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Preuve enregistrée.')));
    } catch(e) {setError(e);}
    finally {if(mounted)setState(()=>busy=false);}
  }
  Future<void> remove() async {
    if(busy || !widget.canEdit || !sameSession || photo==null) return;
    final confirmed = await showDialog<bool>(context:context,builder:(d)=>AlertDialog(
      title:const Text('Supprimer la preuve ?'),
      content:const Text('La photo sera supprimée. La corvée et ses points seront conservés.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Annuler')),
        FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Supprimer'))]));
    if(confirmed!=true || !mounted || !sameSession) return;
    setState(() {busy=true;error=null;});
    try {
      await storage.remove([path]);
      if(mounted)setState(() {photo=null;candidate=null;});
    } catch(e) {setError(e);}
    finally {if(mounted)setState(()=>busy=false);}
  }
  @override
  Widget build(BuildContext context) {
    final current=candidate??photo;
    return Scaffold(appBar:AppBar(title:const Text('Preuve photographique')),
      body:SafeArea(child:ListView(padding:const EdgeInsets.all(20),children:[
        Text(widget.title,style:Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height:8),
        const Text('Photo facultative, accessible uniquement aux membres du foyer. Évite les visages et les informations personnelles.'),
        const SizedBox(height:16),
        if(busy)const LinearProgressIndicator(),
        if(error!=null) ...[Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
          if(!loaded)TextButton(onPressed:busy?null:load,child:const Text('Réessayer'))],
        if(current!=null) ClipRRect(borderRadius:BorderRadius.circular(16),child:AspectRatio(aspectRatio:4/3,
          child:InteractiveViewer(child:Image.memory(current,fit:BoxFit.contain,gaplessPlayback:true,
            errorBuilder:(_,_,_)=>const Center(child:Text('Impossible d’afficher cette photo.')))))),
        if(loaded && current==null) const Padding(padding:EdgeInsets.symmetric(vertical:32),child:Column(children:[
          Icon(Icons.photo_camera_back_outlined,size:56),SizedBox(height:12),Text('Aucune preuve photo') ])),
        if(widget.canEdit && loaded)...[
          const SizedBox(height:16),
          Wrap(spacing:8,runSpacing:8,children:[
            OutlinedButton.icon(onPressed:busy?null:()=>choose(ImageSource.camera),icon:const Icon(Icons.camera_alt_outlined),label:const Text('Prendre une photo')),
            OutlinedButton.icon(onPressed:busy?null:()=>choose(ImageSource.gallery),icon:const Icon(Icons.photo_library_outlined),label:const Text('Galerie')),
          ]),
          if(candidate!=null)...[
            const SizedBox(height:12),
            FilledButton.icon(onPressed:busy?null:upload,icon:const Icon(Icons.cloud_upload_outlined),label:Text(photo==null?'Enregistrer la preuve':'Remplacer la preuve')),
            TextButton(onPressed:busy?null:()=>setState(()=>candidate=null),child:const Text('Annuler la sélection')),
          ] else if(photo!=null)TextButton.icon(onPressed:busy?null:remove,icon:const Icon(Icons.delete_outline),label:const Text('Supprimer la photo')),
          const Text('La photo est compressée et ses métadonnées GPS sont retirées avant l’envoi.',style:TextStyle(fontSize:12)),
        ],
      ])));
  }
}
