package ui.campaigns {
	import blitter.Bl;
	
	import com.greensock.*;
	import com.greensock.easing.*;
	import events.JoinWorldEvent;
	import flash.display.SimpleButton;
	import flash.media.StageVideoAvailabilityReason;
	import flash.net.FileReference;
	import ui.CreateLevelPrompt;
	
	import flash.display.Bitmap;
	import flash.display.BitmapData;
	import flash.display.BlendMode;
	import flash.display.Loader;
	import flash.display.LoaderInfo;
	import flash.display.Sprite;
	import flash.events.Event;
	import flash.events.MouseEvent;
	import flash.net.FileFilter;
	import flash.net.URLRequest;
	import flash.text.TextFieldAutoSize;
	import flash.utils.ByteArray;
	import flash.geom.Point;
	import flash.geom.Rectangle;
	
	import items.ItemId;
	
	import sample.ui.components.*;
	import sample.ui.components.scroll.ScrollBar;
	import sample.ui.components.scroll.ScrollBox;
	
	import states.LobbyState;
	
	import ui.ConfirmPrompt;
	import ui.ConfirmPrompt;
	import ui.profile.FillBox;
	
	import states.LobbyStatePage;
	
    import com.nochump.util.zip.ZipEntry;
    import com.nochump.util.zip.ZipFile;
	
	public class CampaignPage extends assets_CampaignPage {
		
		[Embed(source = "/../media/empty.eelvl", mimeType = "application/octet-stream")] private static var EmptyWorld:Class;

		private var content:Box = new Box();
		private var headerBox:Box = new Box();

		private var headerLabel:Label;
		private var openLevelButton:assets_btn_openlevel = new assets_btn_openlevel();
		private var createLevelButton:assets_btn_createlevel = new assets_btn_createlevel();
		
		public var lobbystate:LobbyState;

		private var loadingFinishedCallback:Function;

		private var file:FileReference = new FileReference();
		private var file2:FileReference = new FileReference();
		private var loader:Loader = new Loader();
			
		public function CampaignPage(loadingFinishedCallback:Function)
		{
			super();

			if (loadingFinishedCallback != null)
				this.loadingFinishedCallback = loadingFinishedCallback;

			headerBox.margin(10, 10, 10, 10);
			content.margin(46,10,10,10);

			bg.width = createLevelButton.width + openLevelButton.width + 20; // -= 210;
			bg.height = openLevelButton.height + 20; // += 27;
			bg.x = (640 - 20 - bg.width) / 2;
			bg.y = 160;
	
			createLevelButton.x = bg.x + (bg.width / 2) - ((createLevelButton.width + openLevelButton.width) / 2);
			openLevelButton.x = createLevelButton.x + createLevelButton.width + 5;
			openLevelButton.y = bg.y + 10;
			createLevelButton.y = bg.y + 10;
			openLevelButton.addEventListener(MouseEvent.CLICK, function():void {
				file.browse([new FileFilter("EE Level (.eelvl, .eelvls)", "*.eelvl;*.eelvls")]);
				file.addEventListener(Event.SELECT, onFileSelected);
			});
			createLevelButton.addEventListener(MouseEvent.CLICK, function():void {
				Global.base.showOnTop(new CreateLevelPrompt(function(n:String, w:int, h:int, g:Number):void {
					createEmptyWorld(w, h, g, n);
				}));
			});
			addChild(openLevelButton);
			addChild(createLevelButton);

			headerLabel = new Label("", 15, "left", 0xFFFFFF, false, "system");
			headerLabel.autoSize = TextFieldAutoSize.LEFT;
			headerBox.add(new Box().margin(0,56,5,56).add(headerLabel));

			headerBox.width = bg.width;
			headerBox.height = bg.height;
			addChild(headerBox);
			content.width = bg.width;
			content.height = bg.height;
			addChild(content);
		}
		
		private function onFileSelected(e:Event):void {
			file.addEventListener(Event.COMPLETE, onFileLoaded);
			file.load();
		}
		
		private function unsavedPrompt(text:String, button:String, callback:Function, ...args):void 
		{
			if(Global.playState.unsavedChanges) {
				var confirmPortal:ConfirmPrompt = new ConfirmPrompt(text, true, button);
				
				Global.base.showOnTop(confirmPortal);
				
				confirmPortal.btn_yes.addEventListener(MouseEvent.MOUSE_DOWN, function(e:MouseEvent):void {
					if (!Global.noSave) Global.cookie.flush();
					callback.apply(null, args);
					confirmPortal.close();
				});
				confirmPortal.btn_no.addEventListener(MouseEvent.MOUSE_DOWN, function(e:MouseEvent):void {
					Global.playerInstance.resetSend = false;
					confirmPortal.close();
				});
			}
			else callback.apply(null, args);
		}
		
		public function joinWorld(worldIndex:int = 0, worldSpawn:int = 0):void {
			unsavedPrompt("Are you sure you want to travel to a sub-world?\nUnsaved changes in this world WILL be saved!", "Leave",
				joinWorld2, worldIndex, worldSpawn);
		}

		private function joinWorld2(worldIndex:int = 0, worldSpawn:int = 0):void 
		{
			if (Global.isValidWorldIndex(worldIndex)) {
				DownloadLevel.SaveLevel(false);
				Bl.forceKeyUp(KeyBinding.risky.key.keyCode);
				Global.isWorldManagerOpen = Global.base.isMenuOpen(Global.base.TITLE_WORLD);
				Global.ui2.goToLobby(null, true);
				Global.worldIndex = worldIndex;
				onFileLoaded(null, Global.worlds[worldIndex], null, worldSpawn);
			}
		}
		
		public function createWorld():void {
			unsavedPrompt("Are you sure you want to create a new sub-world?\nUnsaved changes in this world WILL be saved!", "Create",
				function():void {
					DownloadLevel.SaveLevel(false);
					Global.worlds.push(new EmptyWorld());
					Global.worldNames.push("Untitled World");
					
					Global.unsavedWorlds = true;
					
					Global.base.updateMenu(Global.base.TITLE_WORLD);
				});
		}
		
		public function uploadWorld():void {
			unsavedPrompt("Are you sure you want to upload a new sub-world?\nUnsaved changes in this world WILL be saved!", "Upload",
				function():void {
					file2.browse([new FileFilter("EE Level (.eelvl)", "*.eelvl")]);
					file2.addEventListener(Event.SELECT, onFileSelected2);
				});
		}
		private function onFileSelected2(e:Event):void {
			file2.addEventListener(Event.COMPLETE, onFileLoaded2);
			file2.load();
		}
		private function onFileLoaded2(e:Event = null):void {
			DownloadLevel.SaveLevel(false);
			var data:ByteArray = new ByteArray();
			data.writeBytes(file2.data, 0, file2.data.length);
			Global.worlds.push(data);
			
			file2.data.inflate();
			file2.data.position = 0;
			file2.data.readUTF();
			Global.worldNames.push(file2.data.readUTF());
			
			Global.unsavedWorlds = true;
			
			Global.base.updateMenu(Global.base.TITLE_WORLD);
		}
		
		private function onFileLoaded(e:Event = null, worldData:ByteArray = null, tierData:Object = null, worldSpawn:int = 0):void {
			if (worldData == null && file.name.charAt(file.name.length - 1) == "s") {
				var zip:ZipFile = new ZipFile(file.data);
				trace("Loading zipped .eelvls:");
				for each(var entry:ZipEntry in zip.entries)
				{
					var entryContent:ByteArray = zip.getInput(entry);
					var fileType:String = entry.name.substring(entry.name.indexOf(".") + 1);
					
					if (fileType == "eelvl") {
						var wd:ByteArray = new ByteArray();
						wd.writeBytes(entryContent, 0, entryContent.length);
						Global.worlds.push(wd);
						
						entryContent.inflate();
						entryContent.position = 0;
						entryContent.readUTF();
						Global.worldNames.push(entryContent.readUTF());
						trace(Global.worlds.length-1, Global.worldNames.slice(-1));
						trace(entry.name);
					}
				}
				worldData = Global.worlds[0];
			}
			
			var data:ByteArray = null;
			if(worldData == null) {
				data = file.data;
			} else {
				//data = worldData;
				data = new ByteArray();
				data.writeBytes(worldData, 0, worldData.length);
			}
			data.inflate();
			data.position = 0;
			var owner:String = data.readUTF();
			trace("World owner:  " + owner);
			var worldName:String = data.readUTF();
			trace("World name:   " + worldName);
			var width:int = data.readInt();
			trace("World width:  " + width);
			var height:int = data.readInt() ;
			trace("World height: " + height);
			var gravity:Number = data.readFloat();
			trace("Gravity:      " + gravity);
			var background:uint = data.readUnsignedInt();
			trace("Background:   " + background);
			var description:String = data.readUTF();
			trace("Description:  " + description);
			var capaign:Boolean = data.readBoolean();
			trace("Campaign?     " + capaign);
			var crewId:String = data.readUTF();
			trace("Crew id:      " + crewId);
			var crewName:String = data.readUTF();
			trace("Crew name:    " + crewName);
			var crewStatus:int = data.readInt();
			trace("Crew status:  " + crewStatus);
			var minimap:Boolean = data.readBoolean();
			trace("Minimap?      " + minimap);
			var ownerID:String = data.readUTF();
			trace("Owner ID:     " + ownerID);
			
			//while (data.position < data.length) {
				//var bId:int = data.readInt();
				//var layer:int = data.readInt();
				//var xs:Array = readUShortArray(data);
				//var ys:Array = readUShortArray(data);
				//if (ItemId.isBlockRotateable(bId) || ItemId.isBlockNumbered(bId) || bId === ItemId.GUITAR || bId === ItemId.DRUMS || bId === ItemId.PIANO) {
					//var rot:int = data.readInt();
					//trace(bId, layer, rot);
				//} else if (bId === ItemId.PORTAL || bId === ItemId.PORTAL_INVISIBLE) {
					//var rot:int = data.readInt();
					//var id:int = data.readInt();
					//var tid:int = data.readInt();
					//trace(bId, layer, rot, id, tid);
				//} else if (bId === ItemId.TEXT_SIGN) {
					//var txt:String = data.readUTF();
					//var rot:int = data.readInt();
					//trace(bId, layer, txt, rot);
				//} else if (bId === ItemId.WORLD_PORTAL) {
					//var rId:String = data.readUTF();
					//var sId:int = data.readInt();
					//trace(bId, layer, rId, sId);
				//} else if (bId === ItemId.LABEL) {
					//var txt:String = data.readUTF();
					//var col:String = data.readUTF();
					//var width:int = data.readInt();
					//trace(bId, layer, txt, col, width);
				//} else if (ItemId.isNPC(bId)) {
					//var name:String = data.readUTF();
					//var text1:String = data.readUTF();
					//var text2:String = data.readUTF();
					//var text3:String = data.readUTF();
					//trace(bId, layer, name, text1, text2, text3);
				//} else {
					//trace(bId, layer);
				//}
			//}
			
			var d:NavigationEvent = new NavigationEvent(NavigationEvent.JOIN_WORLD, true, false);
			d.world_id = "PWSingplePlayer";
			d.world_name = worldName;
			d.extra.width = width;
			d.extra.height = height;
			d.extra.owner = crewName == "" ? owner : crewName;
			d.extra.gravity = gravity;
			d.extra.bg = background;
			d.extra.minimap = minimap;
			d.extra.spawn = worldSpawn;
			
			Global.worldInfo.owner = owner;
			Global.worldInfo.worldName = worldName;
			Global.worldInfo.width = width;
			Global.worldInfo.height = height;
			Global.worldInfo.gravity = gravity;
			Global.worldInfo.bg = background;
			Global.worldInfo.desc = description;
			Global.worldInfo.campaign = capaign;
			Global.worldInfo.crewId = crewId;
			Global.worldInfo.crewName = crewName;
			Global.worldInfo.crewStatus = crewStatus;
			Global.worldInfo.minimap = minimap;
			Global.worldInfo.ownerId = ownerID;
			
			Global.newData = data;
			Global.dataPos = data.position;
			dispatchEvent(d);
		}
		
		private function createEmptyWorld(width:int = 25, height:int = 25, gravity:Number = 1, worldName:String = "Untitled World"):void {
			var d:NavigationEvent = new NavigationEvent(NavigationEvent.JOIN_WORLD, true, false);
			var contribution:String = "Cercul1 typo'd the world ID. That is literally all he contributed.";
			d.world_id = "PWSingplePlayer";
			d.world_name = worldName;
			d.extra.width = width;
			d.extra.height = height;
			d.extra.owner = Global.cookie.data.username ? Global.cookie.data.username : "player";
			d.extra.gravity = gravity;
			d.extra.bg = 0;
			d.extra.minimap = true;
			d.extra.spawn = 0;
			
			Global.worldInfo.owner = d.extra.owner;
			Global.worldInfo.worldName = worldName;
			Global.worldInfo.width = width;
			Global.worldInfo.height = height;
			Global.worldInfo.gravity = gravity;
			Global.worldInfo.bg = 0;
			Global.worldInfo.desc = "";
			Global.worldInfo.campaign = false;
			Global.worldInfo.crewId = "";
			Global.worldInfo.crewName = "";
			Global.worldInfo.crewStatus = 1;
			Global.worldInfo.minimap = true;
			Global.worldInfo.ownerId = "made offline";
			Global.dataPos = -1;
			
			dispatchEvent(d);
		}
	}
}