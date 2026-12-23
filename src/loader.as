package {
	import com.greensock.*;
	import flash.display.MovieClip;
	import flash.display.StageQuality;
	import flash.events.Event;
	import flash.text.AntiAliasType;
	import flash.text.TextField;
	import flash.text.TextFormat;
	import flash.utils.getDefinitionByName;
	
	public class loader extends MovieClip {
		[Embed(source="/../media/nokiafc22.ttf", fontFamily="system", embedAsCFF="false", mimeType="application/x-font-truetype")]  
		private var systemFont:Class;
		
		private var t:TextField = new TextField();
		
		public function loader() {
			stage.quality = StageQuality.HIGH;
			
			addEventListener(Event.ENTER_FRAME, function(e:Event):void {
				if (stage.loaderInfo.bytesTotal == 0 || stage.loaderInfo.bytesLoaded != stage.loaderInfo.bytesTotal) return;
				nextFrame();
				var main:Class = Class(getDefinitionByName("EverybodyEdits"));
				addChild(new main());
				removeEventListener(Event.ENTER_FRAME, arguments.callee);
			});
		}
	}
}